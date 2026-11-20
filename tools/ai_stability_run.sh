#!/bin/sh
# Round 20: the stability check alone (selected eval cases, each repeated 3x)
# for a run dir whose full flow already exists, with that run's own settings
# (read from its meta.json). Same gateway path and budgets as tools/ai_eval_run.sh.
# usage: sh tools/ai_stability_run.sh <run dir> <port> [lane suffix, e.g. -b]
cd "/d/Echoes of Rain" || exit 3
D="$1"; PORT="$2"; LANE_ARG="${3:-}"
[ -e "$D/meta.json" ] || { echo "no meta.json in $D"; exit 2; }
[ -s "$D/stability.jsonl" ] && { echo "skip $D (has stability)"; exit 0; }
eval "$(python -X utf8 -I -c "
import json,sys
m=json.load(open(sys.argv[1]+'/meta.json',encoding='utf-8'))
for k in ['provider','model','prompt','effort','thinking','max_out','timeout_ms']: print('%s=%s' % (k.upper(), json.dumps(str(m.get(k,'')))))
print('JSONM=%s' % ('true' if m.get('json_mode') else 'false'))" "$D")"
case "$PROVIDER" in zai) PF=ZAI ;; sensenova) PF=SENSENOVA ;; vyce) PF=VYCE ;; *) echo "unknown provider"; exit 2 ;; esac
LANE="$LANE_ARG"
[ "$MODEL" = glm-4.7-flash ] && LANE="-g47"
W="$(cd "$D" && pwd -W 2>/dev/null || pwd)"
R="D:/Echoes of Rain"
env EOR_DIRECT=1 EOR_AI_PROVIDER=$PROVIDER EOR_${PF}_MODEL=$MODEL EOR_${PF}_PROMPT=$PROMPT EOR_${PF}_REASONING_EFFORT=$EFFORT EOR_${PF}_THINKING=$THINKING \
  EOR_${PF}_JSON_MODE=$JSONM EOR_${PF}_MAX_OUTPUT_TOKENS=$MAX_OUT EOR_${PF}_TIMEOUT_MS=$TIMEOUT_MS EOR_${PF}_MAX_INPUT_TOKENS=4000 \
  EOR_${PF}_BUDGET_FILE=build/r20-evidence/$PROVIDER/budget$LANE.json EOR_EVAL_LOG="$D/eval_log_stability.jsonl" \
  ALLOWED_ORIGINS="http://127.0.0.1:8060" node gateway/src/dev_server.mjs $PORT > "$D/gateway_stability.txt" 2>&1 &
GW=$!
trap 'kill $GW 2>/dev/null' INT TERM HUP EXIT
sleep 2
EOR_ISOLATED_DIR="build/r20-appdata-stab-$PROVIDER" sh tools/godot_isolated.sh --headless --path game --script res://tests/nvidia_eval.gd -- \
  "--set=$R/gateway/eval/zh_npc_eval_v1.json" --cases=D1,D5,D6,D7,H4,H5 --repeat=3 --label="$(basename "$D")" \
  --gateway=http://127.0.0.1:$PORT "--out=$W/stability.jsonl" > "$D/stability.txt" 2>&1
echo "stability rc=$?"
