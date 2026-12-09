# 转写与时间戳对齐

## 文本来源优先级

按顺序尝试，命中即停：

1. **平台字幕**（最快、最准、免费）：`yt-dlp --skip-download --write-subs --write-auto-subs --sub-langs "zh.*,en.*,all" --convert-subs srt`
2. **内嵌字幕轨**：`ffprobe -select_streams s` 有输出即提取，`ffmpeg -i in.mp4 -map 0:s:0 out.srt`
3. **ASR 转写**：以上都没有时，抽音频后调用本机转写工具

自动字幕存在同音字、术语错误、覆盖不全的问题；即便命中字幕，若视频含大量操作演示或图表，仍需补抽帧核验。

## 调用 ASR（Agent 无关）

本技能**不绑定任何特定 Agent 的工具接口**。按当前环境从下面选一种，只要能拿到带时间戳的文本即可：

### 方式 A：Agent 内置转写能力

若当前 Agent 提供音频/视频转写工具或 Skill，直接把 `audio.mp3` 的绝对路径传给它。按它的实际输出格式解析时间戳（见下节）。

### 方式 B：本地 whisper CLI（通用兜底，离线可用）

```bash
# faster-whisper（Python 包，pip install faster-whisper）
faster-whisper "audio.mp3" --model small --language zh --output_format srt --output_dir "outputs/video-summary/<slug>"

# whisper.cpp（编译版，速度快）
./whisper-cli -m models/ggml-small.bin -f "audio.mp3" --output-srt -l zh -of "outputs/video-summary/<slug>/transcript"

# OpenAI whisper（pip install openai-whisper）
whisper "audio.mp3" --model small --language Chinese --output_format srt --output_dir "outputs/video-summary/<slug>"
```

输出为 SRT 文件，时间戳形如 `00:00:13,120 --> 00:01:13,320`。需要说话人分离时，改用 `whisperx` 或 `pyannote` 后处理。

### 方式 C：云端 ASR API

任意提供词级/句级时间戳的语音识别服务均可，返回 JSON 后按字段提取 `start` / `end` / `text`。

### 通用约束

- 推荐输入：16 kHz 单声道 MP3（见 `scripts/extract_audio.sh`），体积约为原视频的 1/6
- 单次处理过长音频容易超时或爆内存：**超过 1 小时先按 10 分钟切段**，分别转写后按时间偏移拼接
- 若无任何 ASR 能力可用，明确告知用户「本环境缺少语音转写工具」，并提供上述安装命令，不要伪造文字稿

## 时间戳格式与换算

不同工具输出格式不同，统一换算成秒区间：

```
格式 1（部分 Agent 工具）： [0:13.120,1:13.320,1]  文本内容
含义：[起始, 结束, 说话人编号]，单位 分:秒.毫秒

格式 2（SRT）：
00:00:13,120 --> 00:01:13,320
文本内容

换算规则：秒 = 分 * 60 + 秒.毫秒
例：1:13.320 → 73.32 秒
```

说话人编号（若工具支持）可用于区分主持人、嘉宾、多人访谈；单人节目通常恒为同一编号或无编号。

## 与画面帧对齐

帧文件名中已带时间戳（如 `text_1318s.jpg`）。对齐方法：

1. 把每段文本换算为秒区间
2. 对每张帧，找到满足 `起始 ≤ 帧时间 < 结束` 的文本段
3. 帧与该段文本组成一个「语义单元」，摘要时同时看到"说了什么"和"画面在做什么"
4. 触发词所在段（如"请看第三张图"）与其后的配图帧配对，注意配图通常延后数秒出现

## 转写误差处理

- 型号、编号、人名、术语最易出错（同音字、数字混淆）
- 用画面信息与上下文交叉校正，例如"歼15弹"与"歼15DT"需结合配图判断
- 无法确认的细节在报告中标注"需以官方信息为准"，不要编造
