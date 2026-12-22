#!/bin/bash
# Сахнаны суретке түсіру: tests/snap.sh GODOT ҚАЛТА kill|free БӨЛІМ сәт1,сәт2
cd "$(dirname "$0")/.."
timeout 100 xvfb-run -a -s "-screen 0 1280x720x24" "$1" $GDARGS --path . --fixed-fps 30 --windowed --resolution 1024x576 --audio-driver Dummy -- --bot=$3 --from=$4 --shots=$2 --only=$5 $6 2>&1 | grep -E "SCRIPT|STUCK|TIMEOUT|at: .*gd" | sort | uniq -c | head -8
