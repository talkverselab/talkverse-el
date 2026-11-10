#!/bin/bash
# Grok 재작성 — 방 「지시 사항」 대신 채팅 첫 메시지에 규칙을 한 번 보내고(허브 공지 11-09 "첫 메시지에서 약속, 그 뒤 한 줄"),
# 같은 채팅에 편 정보만 이어 보낸다. 2026-11-10: 옛 계정(8d79a6f8 방)이 없어져 지시 사항이 옛 판인 방 d73988ce 를 쓰게 됨.
#   bash tools/grok_rewrite_chat_vi.sh <편id> ...      (M4 Chrome 9226 터널)
#   GROK_CHAT=<chat id> 로 기존 규칙 채팅을 이어 쓸 수 있다. 8편마다 새 규칙 채팅(맥락이 길어지면 토큰·품질 손해).
# 결과 data/review/dialogues/<id>_grok_rewrite2.md = [남자판] … [여자판] …  (grok_rewrite_vi.sh 와 같은 형식)
cd "$(dirname "$0")/.."
ROOM=${GROK_ROOM:-https://grok.com/project/d73988ce-2373-4df9-a63d-243bdd71eb3d}
P=9226; CHAT=${GROK_CHAT:-}; N=0; PER=${GROK_PER_CHAT:-8}
RULES=$(mktemp); { cat tools/prompts/grok_project_instructions_vi.md; echo
  echo "위 규칙을 이 채팅의 지시 사항으로 삼아 주세요. 앞으로 이 채팅에는 편 정보(편 코드·인물·장면·반전·판·초안)만 보냅니다. 매번 위 규칙 형식 그대로 답해 주세요. 이해했으면 '확인' 한 단어만 답하세요."; } > "$RULES"
newtab() { curl -s -X PUT "http://127.0.0.1:$P/json/new?$1" | /usr/bin/python3 -c 'import json,sys;print(json.load(sys.stdin)["id"])'; }
closetab() { curl -s "http://127.0.0.1:$P/json/close/$1" >/dev/null; }
new_chat() {  # 규칙 채팅을 새로 열고 CHAT 에 id
  local tid; tid=$(newtab "$ROOM"); sleep 9
  GROK_CDP_PORT=$P perl -e "alarm 120; exec @ARGV" /usr/bin/python3 tools/grok_send.py "$RULES" /dev/null --tab "${ROOM##*/project/}" --wait 60 >/dev/null 2>&1
  CHAT=$(curl -s "http://127.0.0.1:$P/json/list" | /usr/bin/python3 -c 'import json,sys,re
for t in json.load(sys.stdin):
  m=re.match(r"https://grok.com/project/[^?]+\?chat=([0-9a-f-]+)",t["url"])
  if m: print(m.group(1)); break')
  closetab "$tid"; echo "CHAT $CHAT"
}
one() {  # $1 프롬프트, $2 저장
  local tid r; tid=$(newtab "$ROOM?chat=$CHAT"); sleep 9
  r=$(GROK_CDP_PORT=$P perl -e "alarm 240; exec @ARGV" /usr/bin/python3 tools/grok_send.py "$1" "$2" --tab "chat=$CHAT" --wait 180 | tail -1); echo "$r"
  case "$r" in OK*) ;; *) GROK_CDP_PORT=$P perl -e "alarm 30; exec @ARGV" /usr/bin/python3 tools/grok_stop.py "chat=$CHAT"
    GROK_CDP_PORT=$P perl -e "alarm 60; exec @ARGV" /usr/bin/python3 tools/grok_fetch.py "chat=$CHAT" "$2" -1 | tail -1;; esac
  closetab "$tid"
}
[ -z "$CHAT" ] && new_chat
for id in "$@"; do
  f=$(ls assets/data/dialogues/south/R1/*/$id.json) || continue
  [ "$N" -ge "$PER" ] && { new_chat; N=0; }
  out=data/review/dialogues/${id}_grok_rewrite2.md; tmp=$(mktemp -d)
  for g in m f; do
    python3 tools/vi_dialogue.py prompt_$g "$f" > "$tmp/p_$g"
    for try in 1 2 3; do
      one "$tmp/p_$g" "$tmp/o_$g"; sleep 20
      [ "$(grep -cE '^[1-8] [AB] ' "$tmp/o_$g" 2>/dev/null)" -ge 8 ] && grep -q '^킥' "$tmp/o_$g" && break
      echo "RETRY $id $g $try"
    done
  done
  { echo '[남자판]'; sed '/^\[남자판\]$/d' "$tmp/o_m"; echo; echo '[여자판]'; sed '/^\[여자판\]$/d' "$tmp/o_f"; } > "$out"
  rm -rf "$tmp"; N=$((N+1))
  echo "DONE $id"
done
rm -f "$RULES"
