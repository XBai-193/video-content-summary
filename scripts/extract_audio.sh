#!/usr/bin/env bash
# 抽取 ASR 友好音频：16 kHz 单声道 MP3，体积小、转写稳定。
# 用法: bash extract_audio.sh <媒体路径> <输出mp3路径>
set -euo pipefail

MEDIA="${1:?用法: extract_audio.sh <媒体路径> <输出mp3路径>}"
OUT="${2:?用法: extract_audio.sh <媒体路径> <输出mp3路径>}"

mkdir -p "$(dirname "$OUT")"
ffmpeg -y -v error -i "$MEDIA" -vn -acodec libmp3lame -ar 16000 -ac 1 -q:a 4 "$OUT"

echo "AUDIO=$OUT"
ls -lh "$OUT"
