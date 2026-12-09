# video-content-summary

[English](README.md) | [简体中文](README.zh-CN.md)

一个**通用**、不绑定特定 Agent 的视频内容解析 Skill：把远程 URL 或本地视频转成带时间戳的结构化总结。适用于任何支持 Skill 的 AI Agent——Claude Code、Cursor、Codex、Gemini CLI、WorkBuddy 等。

没有任何厂商专属工具调用。技能只依赖 shell 命令（`ffmpeg`、`yt-dlp`、可选的 `whisper`），以及宿主 Agent 自带的文件查看与图像查看能力。

---

## 它能做什么

给定视频 URL 或本地路径，按六步流水线处理：

| 步骤 | 动作 | 说明 |
|---|---|---|
| 1. 获取 | 远程 URL 或本地文件 | 先试平台字幕，再下载媒体（≤720p） |
| 2. 探测 | `ffprobe` | 时长、分辨率、编码、字幕轨 |
| 3. 文本 | 字幕 → ASR | 字幕优先；无字幕时用 Agent 转写工具或本地 whisper |
| 4. 抽帧 | 三路策略 | 场景切换 + 固定间隔 + 文本触发抽帧 |
| 5. 融合 | 按时间戳对齐 | 每段文字与其对应的画面帧配对 |
| 6. 报告 | 深色主题 HTML | 时间轴索引、画面独有信息、局限说明 |

输出是结构化的报告（渲染为 HTML），每条结论都标注 `[MM:SS]`，便于回查原片核对。

---

## 设计原则

- **字幕只是信息源之一，不是全部。** 图表、代码、屏幕文字、实际操作过程都不会出现在字幕里，必须靠关键帧补回来。
- **文本触发抽帧优于均匀采样。** 说话人讲“看这张图”时，对应画面通常在 8–10 秒后才出现，而不是恰好在说这句话的那一刻。
- **时间戳对齐是主干。** 文字与画面共用一条时间轴，组成“语义单元”——同时看到说了什么、画面在做什么。
- **不绑定厂商。** 宿主 Agent 提供什么 ASR 和文件预览工具就用什么，随时可替换。

---

## 安装

把本目录复制到你的 Agent 的 skills 目录。常见位置：

| Agent | Skills 目录 |
|---|---|
| Claude Code | `~/.claude/skills/` |
| Cursor | `.cursor/skills/` |
| Codex | `~/.codex/skills/` |
| Gemini CLI | `~/.gemini/skills/` |
| WorkBuddy | `~/.workbuddy/skills/` |
| 通用 | Agent 扫描 `SKILL.md` 的任意路径 |

技能根目录（`SKILL_DIR`）就是本 `SKILL.md` 所在目录——不写死任何路径。

---

## 用法

用自然语言触发即可：

```
总结这个视频 <URL 或本地路径>
```

```
Summarize this video: <URL or local path>
```

其他可识别的提示词：“这个视频讲了什么”“解析一下这个视频”“what is this video about”“extract key points from this video”。

中间产物与报告写入 `outputs/video-summary/<slug>/`：

```
audio.mp3              ASR 友好音频（16 kHz 单声道）
frames/                抽帧结果 + manifest.log
<标题>.html            最终报告
```

---

## 依赖

| 依赖 | 是否必需 | 用途 |
|---|---|---|
| `ffmpeg` / `ffprobe` | 是 | 媒体探测、音频抽取、抽帧 |
| `yt-dlp` | 远程 URL 必需 | 字幕抓取与媒体下载 |
| ASR 能力 | 无字幕时必需 | Agent 内置转写工具，或本地 `faster-whisper` / `whisper.cpp` / OpenAI `whisper` |
| `playwright-cli` | 可选 | 反爬站点（见 `references/troubleshooting.md`） |

`ffmpeg` 必须是可执行文件，不是同名 PyPI 包。

本地 ASR 兜底示例：

```bash
pip install faster-whisper
faster-whisper "audio.mp3" --model small --language zh --output_format srt --output_dir "outputs/video-summary/<slug>"
```

---

## 目录结构

```
SKILL.md                          工作流与资源索引
scripts/fetch_media.sh            远程/本地媒体统一入口
scripts/probe_media.sh            流信息探测
scripts/extract_audio.sh          抽取 16 kHz 单声道 MP3
scripts/sample_frames.sh          三路抽帧
references/asr-and-alignment.md   文本来源优先级、时间戳对齐
references/frame-sampling.md      抽帧策略与帧数预算
references/troubleshooting.md     环境、反爬、常见报错
assets/report-template.html       深色主题报告模板（含 @标记）
```

---

## 说明

- 只处理你有权访问的内容，遵守站点条款与当地法律。
- 评论类节目只做客观转述，不替观点背书。
- 涉及国家主权与领土的表述使用规范用语。
- 型号、数值、专有名词会结合画面交叉校正；无法确认的项会明确标注，不编造。

## 许可

可自由使用。如二次分发，请注明来源。
