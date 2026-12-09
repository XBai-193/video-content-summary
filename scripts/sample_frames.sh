#!/usr/bin/env bash
# 三路抽帧：场景切换 + 固定间隔 + 指定时间点（文本触发）。
# 用法: bash sample_frames.sh <媒体路径> <输出目录> [场景阈值=0.3] [固定间隔秒=300] [指定时间点,逗号分隔]
# 输出: 帧文件与 manifest.log（清单用 .log 扩展名，避免被透明加密）。
set -euo pipefail

MEDIA="${1:?用法: sample_frames.sh <媒体> <输出目录> [阈值] [间隔] [时间点]}"
OUTDIR="${2:?用法: sample_frames.sh <媒体> <输出目录> [阈值] [间隔] [时间点]}"
SCENE_THRESH="${3:-0.3}"
INTERVAL="${4:-300}"
AT="${5:-}"

mkdir -p "$OUTDIR"
DUR=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$MEDIA")

# 1) 场景切换帧：画面真正变化时才抽，比均匀采样省
ffmpeg -y -v info -i "$MEDIA" \
  -vf "select='gt(scene,${SCENE_THRESH})',showinfo" -an -f null - 2> "$OUTDIR/scene.log" || true

i=0
for t in $(grep "pts_time" "$OUTDIR/scene.log" 2>/dev/null | sed -E 's/.*pts_time:([0-9.]+).*/\1/'); do
  i=$((i+1))
  ffmpeg -y -v error -ss "$t" -i "$MEDIA" -frames:v 1 -q:v 3 \
    "$OUTDIR/scene_$(printf '%02d' "$i")_${t}s.jpg"
done
echo "[scene] $i 帧"

# 2) 固定间隔帧：兜底，防止长段落漏采
TIMES=$(awk -v d="$DUR" -v s="$INTERVAL" 'BEGIN{ for (t=0; t<d; t+=s) printf "%d ", t }')
j=0
for t in $TIMES; do
  j=$((j+1))
  ffmpeg -y -v error -ss "$t" -i "$MEDIA" -frames:v 1 -q:v 3 "$OUTDIR/regular_${t}s.jpg"
done
echo "[regular] $j 帧"

# 3) 指定时间点帧：来自转写文本触发词（如“请放第 N 张图”），需在触发点后延后数秒
if [ -n "$AT" ]; then
  k=0
  IFS=',' read -ra ARR <<< "$AT"
  for t in "${ARR[@]}"; do
    [ -z "$t" ] && continue
    k=$((k+1))
    ffmpeg -y -v error -ss "$t" -i "$MEDIA" -frames:v 1 -q:v 3 "$OUTDIR/text_${t}s.jpg"
  done
  echo "[text-triggered] $k 帧"
fi

ls -1 "$OUTDIR"/*.jpg > "$OUTDIR/manifest.log" 2>/dev/null || true
echo "MANIFEST=$OUTDIR/manifest.log"
echo "DURATION=$DUR"
