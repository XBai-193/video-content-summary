# video-content-summary

A general-purpose Agent Skill for understanding and summarizing video content. Works with **any AI agent** that supports skills — Claude Code, Cursor, Codex, Gemini CLI, WorkBuddy, and others. No vendor-specific tool calls; the skill relies only on shell commands (`ffmpeg`, `yt-dlp`, optional `whisper`) plus the host agent's own file and image viewing abilities.

中文版：这是一个**通用的视频内容解析 Skill**，不绑定任何特定 Agent。支持远程 URL（YouTube / Bilibili / 抖音等）和本地视频文件，输出带时间戳的结构化总结报告。

## What it does

1. **Fetch media** — remote URL or local file; grab platform subtitles first, fall back to media download
2. **Probe** — duration, resolution, codecs, subtitle tracks
3. **Get text** — subtitles first, then ASR (Agent's built-in tool or local whisper CLI)
4. **Sample keyframes** — scene-change + fixed-interval + text-triggered frames
5. **Fuse** — align text segments with frames by timestamp, then summarize
6. **Report** — dark-theme HTML with timeline index and visual-only findings

## Design principles

- Subtitles are a source, not the whole story — keyframes recover charts, code, screen text, and on-screen actions
- Text-triggered frame sampling (e.g. "look at this chart") beats uniform sampling
- Every conclusion carries a `[MM:SS]` timestamp for verification
- No vendor lock-in: swap in whatever ASR and file-preview tools the host agent provides

## Install

Copy this directory into your agent's skills folder. Common locations:

| Agent | Skills directory |
|---|---|
| Claude Code | `~/.claude/skills/` |
| Cursor | `.cursor/skills/` |
| Codex | `~/.codex/skills/` |
| WorkBuddy | `~/.workbuddy/skills/` |
| Generic | any path your agent scans for `SKILL.md` |

Then invoke it with a request like "总结这个视频 <URL 或本地路径>".

## Requirements

- `ffmpeg` / `ffprobe` (executables, not the PyPI package)
- `yt-dlp` for remote URLs
- One ASR capability: the agent's built-in transcription tool, or `faster-whisper` / `whisper.cpp` / OpenAI `whisper` installed locally
- Optional: `playwright-cli` for sites with anti-bot protection (see `references/troubleshooting.md`)

## Contents

```
SKILL.md                          workflow and resources
scripts/fetch_media.sh            remote/local media intake
scripts/probe_media.sh            stream inspection
scripts/extract_audio.sh          16 kHz mono MP3 for ASR
scripts/sample_frames.sh          three-strategy frame sampling
references/asr-and-alignment.md   text sources, timestamp alignment
references/frame-sampling.md      sampling strategies and budget
references/troubleshooting.md     environment, anti-bot, error handling
assets/report-template.html       dark-theme report template
```

## License

Use freely; attribute if you fork and publish.
