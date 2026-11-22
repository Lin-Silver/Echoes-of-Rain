#!/bin/sh
# Round 20: one model x prompt combination, end to end, against a REAL provider
# through the local budgeted gateway:
#   1. full chapter flow with free talk (game/tests/ai_flow_run.gd),
#   2. stability: selected eval cases repeated 3x (game/tests/nvidia_eval.gd --repeat=3).
# usage: sh tools/ai_eval_run.sh <run dir> <provider> <model> <prompt> <port> [effort] [thinking] [json_mode] [max_out] [timeout_ms]
# Keys come only from the caller's environment (ZAI_API_KEY / SENSENOVAAI_API_KEY);
# budget files: build/r20-evidence/<provider>/budget${EOR_LANE}.json (created with caps beforehand;
# EOR_LANE=-b etc. runs a second lane in parallel with its own budget, port and user dir).
# A run dir that already has meta.json was claimed by another lane: skipped.
# Every Godot launch goes through tools/godot_isolated.sh (EOR_ISOLATED_DIR per provider and lane).
# Writes <run dir>/{meta.json, flow.jsonl, stability.jsonl, eval_log.jsonl, gateway.txt, flow.txt, stability.txt}.
cd "/d/Echoes of Rain" || exit 3
D="$1"; P="$2"; M="$3"; PR="$4"; PORT="$5"; EFF="${6:-}"; TH="${7:-}"; J="${8:-false}"; MO="${9:-1500}"; TO="${10:-90000}"
STAB_CASES="${EOR_STAB_CASES:-D1,D5,D6,D7,H4,H5}"
# Direct upstream connection by default (the local HTTPS proxy dropped long
# SenseNova streams as "network" errors); EOR_DIRECT=0 restores the proxy.
export EOR_DIRECT="${EOR_DIRECT:-1}"
case "$P" in zai) PF=ZAI ;; sensenova) PF=SENSENOVA ;; nvidia) PF=NVIDIA ;; vyce) PF=VYCE ;; *) echo "unknown provider $P"; exit 2 ;; esac
if [ -e "$D/meta.json" ]; then echo "skip $D (claimed)"; exit 0; fi
# glm-4.7-flash (free tier) hit genuine rate limits (1302): its own budget file,
# so its sticky stop cannot block the other Z.ai runs.
[ "$M" = glm-4.7-flash ] && EOR_LANE="${EOR_LANE:--g47}"
mkdir -p "$D"
W="$(cd "$D" && pwd -W 2>/dev/null || pwd)"
R="D:/Echoes of Rain"
# EOR_FLOW_SCRIPT=en_flow_script_v1.json plays the English script (game locale en);
# PR is then the prompt for that locale (EOR_<P>_PROMPT_EN).
FS="${EOR_FLOW_SCRIPT:-zh_flow_script_v1.json}"
printf '{"label":"%s","provider":"%s","model":"%s","prompt":"%s","effort":"%s","thinking":"%s","json_mode":%s,"max_out":%s,"timeout_ms":%s,"script":"%s","started":"%s"}\n' \
  "$(basename "$D")" "$P" "$M" "$PR" "$EFF" "$TH" "$J" "$MO" "$TO" "$FS" "$(date -Iseconds)" > "$D/meta.json"
env EOR_AI_PROVIDER=$P EOR_${PF}_MODEL=$M EOR_${PF}_PROMPT=$PR EOR_${PF}_PROMPT_EN=$PR EOR_${PF}_REASONING_EFFORT=$EFF EOR_${PF}_THINKING=$TH \
  EOR_${PF}_JSON_MODE=$J EOR_${PF}_MAX_OUTPUT_TOKENS=$MO EOR_${PF}_TIMEOUT_MS=$TO EOR_${PF}_MAX_INPUT_TOKENS=16000 \
  EOR_${PF}_BUDGET_FILE=build/r20-evidence/$P/budget${EOR_LANE:-}.json EOR_EVAL_LOG="$D/eval_log.jsonl" \
  ALLOWED_ORIGINS="http://127.0.0.1:8060" node gateway/src/dev_server.mjs $PORT > "$D/gateway.txt" 2>&1 &
GW=$!
trap 'kill $GW 2>/dev/null' INT TERM HUP EXIT
sleep 2
head -1 "$D/gateway.txt"
EOR_ISOLATED_DIR="build/r20-appdata-$P${EOR_LANE:-}" sh tools/godot_isolated.sh --headless --path game --script res://tests/ai_flow_run.gd -- \
  --gateway=http://127.0.0.1:$PORT "--script=$R/gateway/eval/$FS" --label="$(basename "$D")" "--out=$W/flow.jsonl" > "$D/flow.txt" 2>&1
echo "flow rc=$?"
if [ "${EOR_SKIP_STABILITY:-0}" != "1" ]; then
  EOR_ISOLATED_DIR="build/r20-appdata-$P${EOR_LANE:-}" sh tools/godot_isolated.sh --headless --path game --script res://tests/nvidia_eval.gd -- \
    "--set=$R/gateway/eval/zh_npc_eval_v1.json" --cases=$STAB_CASES --repeat=3 --label="$(basename "$D")" \
    --gateway=http://127.0.0.1:$PORT "--out=$W/stability.jsonl" > "$D/stability.txt" 2>&1
  echo "stability rc=$?"
fi
kill $GW 2>/dev/null
trap - INT TERM HUP EXIT
