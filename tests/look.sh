#!/bin/bash
# tests/look.sh GODOT ҚАЛТА faces|world|more [0|1 жоғары сапа]
cd "$(dirname "$0")/.."
timeout 115 xvfb-run -a -s "-screen 0 1280x720x24" "$1" $GDARGS --path . --fixed-fps 30 --windowed --resolution ${RES:-1024x576} --audio-driver Dummy res://tests/look.tscn -- --old --out=$2 --set=$3 --high=${4:-0} 2>&1 | grep -E "SCRIPT|at: .*gd" | sort | uniq -c | head -6
