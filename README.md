# video-content-summary

[English](README.md) | [简体中文](README.zh-CN.md)

An **agent-agnostic** Skill that turns a video — remote URL or local file — into a structured, timestamped summary. It works with any AI agent that supports Skills: Claude Code, Cursor, Codex, Gemini CLI, WorkBuddy, and others.

No vendor-specific tool calls. The skill depends only on shell commands (`ffmpeg`, `yt-dlp`, optional `whisper`) plus the host agent's own file and image-viewing abilities.

---

## What it does

Given a video URL or a local path, the skill runs a six-step pipeline:

| Step | Action | Notes |
|---|---|---|
| 1. Fetch | Remote URL or local file | Tries platform subtitles first, then downloads media (≤720p) |
| 2. Probe | `ffprobe` | Duration, resolution, codecs, subtitle tracks |
| 3. Text | Subtitles → ASR | Subtitles preferred; ASR fallback via agent tool or local whisper |
| 4. Frames | Three-strategy sampling | Scene-change + fixed-interval + text-triggered frames |
| 5. Fuse | Align by timestamp | Each text segment pairs with the frames it describes |
| 6. Report | Dark-theme HTML | Timeline index, visual-only findings, caveats |

The output is a Markdown-style structured report rendered as HTML, with every conclusion tagged `[MM:SS]` so it can be verified against the original video.

---

## Design principles

- **Subtitles are one source, not the whole story.** Charts, code, on-screen text, and physical actions never appear in subtitles; keyframes recover them.
- **Text-triggered sampling beats uniform sampling.** When the speaker says "look at this chart", the relevant frame usually appears 8–10 seconds later — not at the exact moment of the phrase.
- **Timestamp alignment is the backbone.** Text and frames share one timeline, producing "semantic units" that show both what was said and what was shown.
- **No vendor lock-in.** Swap in whatever ASR and file-preview tools the host agent provides.

---

## Install

Copy this directory into your agent's skills folder. Common locations:

| Agent | Skills directory |
|---|---|
| Claude Code | `~/.claude/skills/` |
| Cursor | `.cursor/skills/` |
| Codex | `~/.codex/skills/` |
| Gemini CLI | `~/.gemini/skills/` |
| WorkBuddy | `~/.workbuddy/skills/` |
| Generic | any path your agent scans for `SKILL.md` |

The skill root (`SKILL_DIR`) is simply the directory containing `SKILL.md` — no hardcoded paths.

---

## Usage

Invoke it with a natural request:

```
Summarize this video: <URL or local path>
```

```
总结这个视频 <URL 或本地路径>
```

Other recognized prompts: "这个视频讲了什么", "解析一下这个视频", "what is this video about", "extract key points from this video".

Artifacts are written to `outputs/video-summary/<slug>/`:

```
audio.mp3              ASR-ready audio (16 kHz mono)
frames/                sampled keyframes + manifest.log
<标题>.html            final report
```

---

## Requirements

| Dependency | Required | Purpose |
|---|---|---|
| `ffmpeg` / `ffprobe` | Yes | Media probing, audio extraction, frame sampling |
| `yt-dlp` | For remote URLs | Subtitle fetch and media download |
| ASR capability | When no subtitles | Agent's built-in transcription tool, or local `faster-whisper` / `whisper.cpp` / OpenAI `whisper` |
| `playwright-cli` | Optional | Anti-bot sites (see `references/troubleshooting.md`) |

`ffmpeg` must be the executable, not the PyPI package of the same name.

Local ASR fallback examples:

```bash
pip install faster-whisper
faster-whisper "audio.mp3" --model small --language zh --output_format srt --output_dir "outputs/video-summary/<slug>"
```

---

## Contents

```
SKILL.md                          workflow and resource index
scripts/fetch_media.sh            remote/local media intake
scripts/probe_media.sh            stream inspection
scripts/extract_audio.sh          16 kHz mono MP3 extraction
scripts/sample_frames.sh          three-strategy frame sampling
references/asr-and-alignment.md   text source priority, timestamp alignment
references/frame-sampling.md      sampling strategies and frame budget
references/troubleshooting.md     environment, anti-bot, common errors
assets/report-template.html       dark-theme report template (with @markers)
```

---

## Notes

- Only process content you are authorized to access; respect site terms and local law.
- Commentary programs are summarized objectively without endorsing viewpoints.
- Territorial and sovereignty-related wording follows standard formal usage.
- Model names, figures, and proper nouns are cross-checked against frames; uncertain items are flagged rather than invented.

## License

Use freely. If you fork and publish, please attribute the source.
