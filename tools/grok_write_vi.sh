#!/bin/bash
# Grok 이 뼈대만 받고 대사를 처음부터 쓴다(2026-11-19). 채팅 첫 메시지에 규칙, 이어서 편마다 남자판·여자판 뼈대.
#   bash tools/grok_write_vi.sh --north <편id> ...   (M4 Chrome 9226 터널, 「빠른」 모드)
#   GROK_PER_CHAT(기본 25)편마다 새 규칙 채팅(uk: 20~30편마다 새 방). 답은 data/review/dialogues/<id>_north_grokw_{m,f}.md
#   줄 수·화자 순서가 뼈대와 다르면(끊김) 같은 채팅에서 두 번까지 다시. 받으면 grok_write_vi.py take.
cd "$(dirname "$0")/.."
# FIX=1: Gemini 지적 반영(2026-11-23) — 지금 대사 + Gemini 답(fprompt·bfprompt), 답은 *_grokfix*.md
PR=prompt; BPR=bprompt; SUF=grokw; [ "$FIX" = 1 ] && { PR=fprompt; BPR=bfprompt; SUF=grokfix; }
NORTH=; B=; RF=tools/prompts/grok_rules_north_vi.md
[ "$1" = --north ] && { NORTH=--north; shift; }
[ "$1" = --bundle ] && { B=$2; shift 2; RF=tools/prompts/grok_rules_south_vi.md; }   # 옛 묶음: --bundle r1|r2|flirt <번호> ...
ROOM=${GROK_ROOM:-https://grok.com/project/d73988ce-2373-4df9-a63d-243bdd71eb3d}
P=9226; CHAT=${GROK_CHAT:-}; N=0; PER=${GROK_PER_CHAT:-25}
RULES=$(mktemp); { cat $RF; echo
  echo "위 규칙을 이 채팅의 지시 사항으로 삼아 주세요. 이해했으면 '확인' 한 단어만 답하세요."; } > "$RULES"
newtab() { curl -s -X PUT "http://127.0.0.1:$P/json/new?$1" | /usr/bin/python3 -c 'import json,sys;print(json.load(sys.stdin)["id"])'; }
closetab() { curl -s "http://127.0.0.1:$P/json/close/$1" >/dev/null; }
new_chat() {
  local tid; tid=$(newtab "$ROOM"); sleep 9
  GROK_CDP_PORT=$P perl -e "alarm 120; exec @ARGV" /usr/bin/python3 tools/grok_send.py "$RULES" /dev/null --tab "${ROOM##*/project/}" --wait 60 >/dev/null 2>&1
  CHAT=$(curl -s "http://127.0.0.1:$P/json/list" | /usr/bin/python3 -c 'import json,sys,re
for t in json.load(sys.stdin):
  m=re.match(r"https://grok.com/project/[^?]+\?chat=([0-9a-f-]+)",t["url"])
  if m and "d73988ce" in t["url"]: print(m.group(1)); break')
  closetab "$tid"; echo "CHAT $CHAT"
}
one() {
  local tid r; tid=$(newtab "$ROOM?chat=$CHAT"); sleep 9
  r=$(GROK_CDP_PORT=$P perl -e "alarm 240; exec @ARGV" /usr/bin/python3 tools/grok_send.py "$1" "$2" --tab "chat=$CHAT" --wait 180 | tail -1); echo "$r"
  case "$r" in OK*) ;; *) GROK_CDP_PORT=$P perl -e "alarm 30; exec @ARGV" /usr/bin/python3 tools/grok_stop.py "chat=$CHAT"
    GROK_CDP_PORT=$P perl -e "alarm 60; exec @ARGV" /usr/bin/python3 tools/grok_fetch.py "chat=$CHAT" "$2" -1 | tail -1;; esac
  closetab "$tid"
}
ok8() { python3 tools/grok_write_vi.py check "$1" "$3" $2 >/dev/null; }
[ -z "$CHAT" ] && new_chat
[ -z "$CHAT" ] && { echo "NOCHAT"; exit 1; }
for id in "$@"; do
  [ "$N" -ge "$PER" ] && { new_chat; N=0; }
  tmp=$(mktemp -d); base=data/review/dialogues/${id}${NORTH:+_north}_$SUF
  if [ -n "$B" ]; then
    base=data/review/dialogues/bundle_${B}_${id}_$SUF; python3 tools/grok_write_vi.py $BPR $B $id > "$tmp/p"
    for try in 1 2 3; do
      o=$(one "$tmp/p" "$base.md"); echo "$o"; sleep 15
      { grep -qiE '한도|limit reached|rate limit' "$base.md" || echo "$o" | grep -qiE '한도에 도달|limit reached|rate limit'; } && { echo "LIMIT $B-$id"; rm -f "$base.md"; exit 2; }
      python3 tools/grok_write_vi.py bcheck $B $id "$base.md" && break
      echo "RETRY $B-$id $try"
    done
    rm -rf "$tmp"; N=$((N+1)); echo "GOT $B-$id"; continue
  fi
  for g in m f; do
    python3 tools/grok_write_vi.py $PR "$id" $g $NORTH > "$tmp/p_$g"
    for try in 1 2 3; do
      o=$(one "$tmp/p_$g" "${base}_$g.md"); echo "$o"; sleep 15
      { grep -qiE '한도|limit reached|rate limit' "${base}_$g.md" || echo "$o" | grep -qiE '한도에 도달|limit reached|rate limit'; } && { echo "LIMIT $id"; rm -f "${base}_$g.md"; exit 2; }
      ok8 "$id" "$NORTH" "${base}_$g.md" && break
      echo "RETRY $id $g $try"
    done
  done
  rm -rf "$tmp"; N=$((N+1))
  python3 tools/grok_write_vi.py take "$id" "${base}_m.md" "${base}_f.md" $NORTH && echo "DONE $id" || echo "FAIL $id"
done
rm -f "$RULES"
