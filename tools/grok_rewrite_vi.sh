#!/bin/bash
# 각 단계는 alarm 으로 상한(2026-11-03 밤 Chrome 멈춤 → 전송 단계 4시간 대기 사고).
# 편마다 새 대화방에서 Grok 재작성(중국어앱 GROK_PROMPT_GUIDE: 한 방에 여러 편 → 답 순서 꼬임). 끝나면 탭 닫음.
#   bash tools/grok_rewrite_vi.sh <편id> ...   (M4 Chrome 9226 터널, 방 「베트남어 회화 검수」 project/d73988ce)
cd "$(dirname "$0")/.."
ROOM=https://grok.com/project/d73988ce-2373-4df9-a63d-243bdd71eb3d
for id in "$@"; do
  f=$(ls assets/data/dialogues/south/R1/*/$id.json) || continue
  p=$(mktemp); python3 tools/vi_dialogue.py prompt "$f" > "$p"
  tid=$(curl -s -X PUT "http://127.0.0.1:9226/json/new?$ROOM" | /usr/bin/python3 -c 'import json,sys;print(json.load(sys.stdin)["id"])'); sleep 9
  out=data/review/dialogues/${id}_grok_rewrite2.md
  GROK_CDP_PORT=9226 perl -e "alarm 420; exec @ARGV" /usr/bin/python3 tools/grok_send.py "$p" "$out" --tab project/d73988ce --wait 300 | tail -1
  GROK_CDP_PORT=9226 perl -e "alarm 420; exec @ARGV" /usr/bin/python3 tools/grok_wait.py project/d73988ce 1 300 | tail -1
  sleep 30; GROK_CDP_PORT=9226 perl -e "alarm 120; exec @ARGV" /usr/bin/python3 tools/grok_fetch.py project/d73988ce "$out" -1 | tail -1
  curl -s "http://127.0.0.1:9226/json/close/$tid" >/dev/null; rm -f "$p"
  echo "DONE $id"
done
