#!/usr/bin/env bash
# 探测媒体基本信息与字幕轨。
# 用法: bash probe_media.sh <媒体路径>
# 输出: stdout 打印 ffprobe JSON 与字幕轨检测结果；退出码 0 表示探测成功。
set -euo pipefail

MEDIA="${1:?用法: probe_media.sh <媒体路径>}"
[ -f "$MEDIA" ] || { echo "ERROR: 文件不存在: $MEDIA" >&2; exit 1; }

echo "=== format & streams ==="
ffprobe -v error \
  -show_entries format=duration,size,bit_rate:stream=index,codec_type,codec_name,width,height,r_frame_rate,sample_rate,channels:stream_tags=language \
  -of json "$MEDIA"

echo "=== subtitle tracks ==="
SUBS=$(ffprobe -v error -select_streams s \
  -show_entries stream=index,codec_name:stream_tags=language -of csv=p=0 "$MEDIA" 2>/dev/null || true)
if [ -z "$SUBS" ]; then
  echo "NONE"
else
  echo "$SUBS"
fi

echo "=== duration (seconds) ==="
ffprobe -v error -show_entries format=duration -of csv=p=0 "$MEDIA"
