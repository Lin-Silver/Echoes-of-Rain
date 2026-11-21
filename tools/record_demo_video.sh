#!/bin/sh
# Records demo-video footage segments with Godot Movie Maker (1920x1080, 30 fps,
# game audio) into build/video/raw/<seg>.avi, one isolated run per segment.
# usage: sh tools/record_demo_video.sh <seg>[:zoom] [...]   (GATEWAY=http://127.0.0.1:8797 for "ai")
# Trailer segments (t_*) are recorded clean (no HUD) at the given camera zoom.
# Segments: dream arrival combat_w combat_m guide ai boss ending (see game/tests/demo_video.gd).
cd "/d/Echoes of Rain" || exit 3
mkdir -p build/video/raw build/video/logs
V="$(pwd -W)/build/video/raw"
for spec in "$@"; do
  s="${spec%%:*}"
  G=""
  case "$s" in t_*) z="${spec#*:}"; [ "$z" = "$spec" ] && z=1.0; G="--clean --zoom=$z" ;; esac
  [ "$s" = ai ] && G="--gateway=${GATEWAY:-http://127.0.0.1:8797}"
  EOR_ISOLATED_DIR=build/video-appdata timeout 1500 sh tools/godot_isolated.sh --path game \
    --write-movie "$V/$s.avi" --fixed-fps 30 --max-fps 30 res://tests/demo_video.tscn -- --seg=$s $G \
    > build/video/logs/$s.txt 2>&1
  echo "$s rc=$? $(grep -E '^SEG .* end|frames at 30 FPS' build/video/logs/$s.txt | tr '\n' ' ')"
done
