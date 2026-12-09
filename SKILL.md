---
name: video-content-summary
description: This skill should be used when the user wants to understand, summarize, or extract key points from a video, whether it is a remote URL (YouTube, Bilibili, 抖音, 微博等) or a local video file (mp4, mkv, mov, flv, webm). It runs a full pipeline — probe media, obtain text via subtitles or speech recognition, sample keyframes with text-triggered timing, fuse text and visual information by timestamp, and render a dark-theme HTML report. Trigger phrases include "总结这个视频", "这个视频讲了什么", "解析一下这个视频", "帮我看这个视频", "视频内容总结", "summarize this video", "what is this video about", "extract key points from this video". Agent-agnostic: relies only on shell commands (ffmpeg / yt-dlp / whisper) plus the host agent's own file and image viewing abilities.
---

# 视频内容解析总结

## Overview

把一个视频（远程 URL 或本地文件）转换为结构化的内容总结。核心原则：

1. **字幕优先，ASR 兜底**——平台字幕最准最省，没有再转写
2. **文本不等于全部信息**——画面里的图表、代码、屏幕文字、操作过程不在字幕中，必须抽帧补齐
3. **时间戳对齐**——文字段与画面帧按时间配对，形成"语义单元"
4. **文本触发抽帧**——从转写文本中找"请看这张图"等指向词，比单纯场景检测有效得多

## 适用与不适用

适用：讲解、访谈、教程、评测、会议录像、课程视频等需要理解内容的场景。

不适用：纯音乐/无对白视频（需改用纯画面理解）；用户只想要下载或转码（直接用 yt-dlp / ffmpeg，无需本流程）。

## 环境自检

开始前确认工具链（详见 `references/troubleshooting.md`）：

```bash
command -v ffmpeg ffprobe yt-dlp
```

任一缺失先补齐；`ffmpeg` 必须是可执行文件，不是同名 Python 包。

## 工作流

技能根目录记为 `SKILL_DIR`，即本 SKILL.md 所在目录。不同 Agent 的安装路径不同（如 `~/.claude/skills/`、`~/.workbuddy/skills/`、项目内 `.skills/` 等），不要写死路径，用实际路径替换。

### Step 1 获取媒体

```bash
bash "$SKILL_DIR/scripts/fetch_media.sh" "<URL或本地路径>" "outputs/video-summary/<slug>"
```

脚本自动区分远程与本地：远程先尝试只取字幕、再下载 720p 以内媒体；本地文件直接引用不复制。读取输出的 `MEDIA=` 与 `SUBS=` 两行作为后续输入。

`<slug>` 用日期加标题的简短标识，例如 `2026-12-09_zhuhai-airshow`。

### Step 2 探测媒体

```bash
bash "$SKILL_DIR/scripts/probe_media.sh" "<MEDIA>"
```

记录时长、分辨率、编码、字幕轨。字幕轨为 `NONE` 时进入 ASR 路径。

### Step 3 获取文本

按 `references/asr-and-alignment.md` 的优先级执行：

- `SUBS` 非 `NONE` → 解析 SRT，得到带时间戳的文本，跳过转写
- 否则抽音频后调用转写工具：

```bash
bash "$SKILL_DIR/scripts/extract_audio.sh" "<MEDIA>" "outputs/video-summary/<slug>/audio.mp3"
```

然后调用当前 Agent 可用的任意 ASR 能力（内置转写工具、语音转写 Skill、或本地 whisper CLI 均可）转写该音频。本技能不绑定任何特定 Agent 的工具接口，只要能拿到「带时间戳的文本」即可。

**通用本地兜底方案**：若当前 Agent 没有内置 ASR 工具，用 `whisper.cpp` 或 `faster-whisper`：

```bash
# faster-whisper（需 pip install faster-whisper）
faster-whisper "audio.mp3" --model small --language zh --output_format srt --output_dir "outputs/video-summary/<slug>"

# 或 whisper.cpp 输出 SRT 后解析时间戳
```

无论用哪种方式，最终文本需带时间戳，格式形如 `[0:13.120,1:13.320,1] 文本`（`[起始, 结束, 说话人]`，单位 `分:秒.毫秒`），或 SRT 的 `00:00:13,120 --> 00:01:13,320`。按 `分*60+秒` 换算成秒区间。

超过 5 小时或 1 GB 的媒体先按时间切段分别转写，再按偏移拼接。具体工具选型与输出解析见 `references/asr-and-alignment.md`。

### Step 4 抽帧与视觉核验

先跑一次基础抽帧：

```bash
bash "$SKILL_DIR/scripts/sample_frames.sh" "<MEDIA>" "outputs/video-summary/<slug>/frames" 0.3 300
```

然后**读转写文本，找指向画面的触发词**（请看 / 放第 N 张图 / 如图 / 看这里 / 屏幕上 / 这个按钮），把命中时间**加 8–10 秒**后重跑脚本的第五参数：

```bash
bash "$SKILL_DIR/scripts/sample_frames.sh" "<MEDIA>" "<frames目录>" 0.3 300 "549,1029,1318,2032"
```

按 `references/frame-sampling.md` 调整阈值与间隔，控制总帧数在 1 小时 30–40 帧以内。随后读取 `manifest.log`，剔除黑场、白场、纯主播特写帧，对保留的帧用图像查看能力逐张核验，记录画面独有信息（配图内容、屏幕文字、图表数值、装备/界面细节）。

### Step 5 融合理解

把文字段与帧时间戳配对成语义单元，再做分段摘要：

- 长视频（转写超过 1 万字）按 5–10 分钟切块，先逐块提炼，再汇总，避免整篇塞入上下文丢失细节
- 每条结论标注 `[MM:SS]`，便于回查原片
- 型号、人名、术语等易错项用画面与上下文交叉校正，无法确认的标注"需以官方信息为准"
- 评论类节目只做客观转述，不作立场背书；涉及国家主权与领土的表述使用规范用语

### Step 6 生成报告

复制 `assets/report-template.html`，替换其中所有 `@标记` 区域，写入 `outputs/video-summary/<slug>/<标题>.html`。最后用当前 Agent 的文件展示/预览能力把报告呈现给用户（如 IDE 预览面板、文件卡片或直接给出路径）。

报告必须包含：一句话总结、核心要点、时间轴索引、画面补充清单、流程复盘与局限。

## 质量检查清单

交付前逐项确认：

- [ ] 文本来源已说明（平台字幕 / 内嵌字幕 / ASR）
- [ ] 抽帧覆盖了触发词指向的配图，而非只有主播特写
- [ ] 报告中的关键结论都带时间戳
- [ ] 明确列出了"仅画面可见"的信息，体现多源融合价值
- [ ] 识别误差与不确定项已标注，未编造细节
- [ ] 中间产物（音频、帧、清单）保留在工作目录，便于复核

## Resources

### scripts/

- `fetch_media.sh` — 统一处理 URL 与本地文件，输出 `MEDIA=` / `SUBS=`
- `probe_media.sh` — 探测流信息与字幕轨
- `extract_audio.sh` — 抽取 16 kHz 单声道 MP3
- `sample_frames.sh` — 场景切换 + 固定间隔 + 指定时间点三路抽帧

### references/

- `asr-and-alignment.md` — 文本来源优先级、转写工具调用、时间戳换算与对齐、误差处理
- `frame-sampling.md` — 抽帧策略、阈值调优、帧数预算、丢弃规则
- `troubleshooting.md` — 环境自检、Windows/加密/代理注意事项、常见报错

### assets/

- `report-template.html` — 深色主题报告模板，含 `@标记` 占位区
