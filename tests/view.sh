#!/bin/bash
# tests/view.sh GODOT ҚАЛТА "аты|әлем|камера|нысана|fov|кейіпкерлер" ...
cd "$(dirname "$0")/.."; G=$1; O=$2; shift 2; mkdir -p "$O"
timeout ${T:-110} xvfb-run -a -s "-screen 0 1280x720x24" "$G" --path . --fixed-fps 30 --windowed --resolution ${RES:-1024x576} --audio-driver Dummy res://tests/view.tscn -- $OPT --out="$O" "${@/#/--v=}" 2>&1 | grep -E "SCRIPT|SHADER|ERROR|at: .*gd|VIEW" | sort | uniq -c | head -12
