#!/bin/bash
# 언어감각 영상 한 편을 1280폭으로 줄여 서버 자리(R2 video/vi/<이름>.mp4)에 덮어 올린다.
#   tools/sense_video_put.sh <원본.mp4> <sense_L3 | sense_L3_north …>
set -e
S="$1"; N="$2"; O="$(mktemp -d)/$N.mp4"
[ -f "$S" ] || { echo "원본 없음: $S"; exit 1; }
ffmpeg -v error -y -i "$S" -vf "scale=1280:-2" -c:v libx264 -crf 24 -preset medium -c:a aac -b:a 128k -movflags +faststart "$O"
npx -y wrangler@4 r2 object put "talkverse-art/video/vi/$N.mp4" --file "$O" --content-type video/mp4 --remote 2>&1 | tail -1
L=$(curl -sI -m 15 "https://auth.talkverse.uk/art/video/vi/$N.mp4?t=$(date +%s)" | grep -i "^content-length" | tr -d '\r' | awk '{print $2}')
echo "$N 로컬 $(stat -f %z "$O") 서버 $L $(ffprobe -v error -show_entries format=duration -of csv=p=0 "$O")초"
