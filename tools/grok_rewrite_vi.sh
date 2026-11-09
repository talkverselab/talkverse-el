#!/bin/bash
# 편마다 Grok 재작성 — 남자판·여자판을 새 대화방 두 개로 따로 받는다(2026-11-09: 옛 계정 Grok 은 두 벌을 한 답으로 주면 중간에 자른다).
# 각 단계는 alarm 으로 상한(2026-11-03 밤 Chrome 멈춤 → 전송 단계 4시간 대기 사고). 끝나면 탭 닫음.
#   bash tools/grok_rewrite_vi.sh <편id> ...   (M4 Chrome 9226 터널, 방 「베트남어 회화 검수」 — ROOM)
# 결과 data/review/dialogues/<id>_grok_rewrite2.md = [남자판] … [여자판] …
cd "$(dirname "$0")/.."
# 방은 계정마다 다르다(옛 계정 Tina King 8d79a6f8 = 2026-11-09 재로그인 뒤, 11-03~11-09 계정 d73988ce). GROK_ROOM 으로 바꾼다.
ROOM=${GROK_ROOM:-https://grok.com/project/8d79a6f8-378b-47cb-b594-49e70fd70c0d}
FRAG=project/${ROOM##*/project/}; FRAG=${FRAG:0:16}
one() {  # $1 = 프롬프트 파일, $2 = 저장 파일
  tid=$(curl -s -X PUT "http://127.0.0.1:9226/json/new?$ROOM" | /usr/bin/python3 -c 'import json,sys;print(json.load(sys.stdin)["id"])'); sleep 9
  # 답은 3분까지만 기다린다 — 넘으면 생성 중지(사용자 지시 2026-11-10, 토큰 낭비 방지). 잘린 답은 아래 재시도가 처리.
  r=$(GROK_CDP_PORT=9226 perl -e "alarm 240; exec @ARGV" /usr/bin/python3 tools/grok_send.py "$1" "$2" --tab "$FRAG" --wait 180 | tail -1); echo "$r"
  case "$r" in OK*) ;; *) GROK_CDP_PORT=9226 perl -e "alarm 30; exec @ARGV" /usr/bin/python3 tools/grok_stop.py "$FRAG"
    GROK_CDP_PORT=9226 perl -e "alarm 60; exec @ARGV" /usr/bin/python3 tools/grok_fetch.py "$FRAG" "$2" -1 | tail -1;; esac
  curl -s "http://127.0.0.1:9226/json/close/$tid" >/dev/null
}
for id in "$@"; do
  f=$(ls assets/data/dialogues/south/R1/*/$id.json) || continue
  out=data/review/dialogues/${id}_grok_rewrite2.md; tmp=$(mktemp -d)
  for g in m f; do
    python3 tools/vi_dialogue.py prompt_$g "$f" > "$tmp/p_$g"
    for try in 1 2 3; do  # 답이 중간에 잘리면(8줄·킥이 없으면) 새 채팅으로 다시
      one "$tmp/p_$g" "$tmp/o_$g"; sleep 20
      [ "$(grep -cE '^[1-8] [AB] ' "$tmp/o_$g" 2>/dev/null)" -ge 8 ] && grep -q '^킥' "$tmp/o_$g" && break
      echo "RETRY $id $g $try"
    done
  done
  { echo '[남자판]'; sed '/^\[남자판\]$/d' "$tmp/o_m"; echo; echo '[여자판]'; sed '/^\[여자판\]$/d' "$tmp/o_f"; } > "$out"
  rm -rf "$tmp"
  echo "DONE $id"
done
