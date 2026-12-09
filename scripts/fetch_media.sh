#!/usr/bin/env bash
# 统一入口：把「远程 URL」或「本地文件」变成工作目录里可处理的媒体。
# 用法: bash fetch_media.sh <URL或本地路径> <工作目录>
# 输出: 最后两行固定为 MEDIA=<路径> 与 SUBS=<字幕路径或 NONE>，供后续步骤解析。
set -euo pipefail

SRC="${1:?用法: fetch_media.sh <URL或本地路径> <工作目录>}"
WORK="${2:?用法: fetch_media.sh <URL或本地路径> <工作目录>}"
mkdir -p "$WORK"

SUBS="NONE"

if [[ "$SRC" =~ ^https?:// ]]; then
  echo "[fetch] 远程 URL，先尝试只取字幕（不下载媒体）"
  yt-dlp --skip-download --write-subs --write-auto-subs \
    --sub-langs "zh.*,en.*,all" --convert-subs srt \
    -o "$WORK/source.%(ext)s" "$SRC" || echo "[fetch] 无可用字幕，稍后走 ASR"

  SUBFILE=$(ls "$WORK"/source*.srt 2>/dev/null | head -1 || true)
  [ -n "$SUBFILE" ] && SUBS="$SUBFILE"

  echo "[fetch] 下载媒体（上限 720p，控制体积）"
  yt-dlp -f "bv*[height<=720]+ba/b[height<=720]/b" \
    --merge-output-format mp4 \
    -o "$WORK/source.%(ext)s" "$SRC"

  MEDIA=$(ls "$WORK"/source.* 2>/dev/null | grep -Ev '\.(srt|vtt|ass|json|jpg|webp)$' | head -1)
else
  echo "[fetch] 本地文件，直接引用（不复制，避免大文件占空间）"
  [ -f "$SRC" ] || { echo "ERROR: 文件不存在: $SRC" >&2; exit 1; }
  MEDIA="$SRC"
fi

[ -f "$MEDIA" ] || { echo "ERROR: 未获得可用媒体文件" >&2; exit 1; }

echo "MEDIA=$MEDIA"
echo "SUBS=$SUBS"
