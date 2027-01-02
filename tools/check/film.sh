#!/bin/bash
# Бір көріністі ойнатып, әр N секунд сайын суретін сақтайды. Видеокартасыз Linux-та да жүреді (xvfb мен lavapipe керек), бірақ баяу.
# GODOT=godot tools/check/film.sh hatch 4 /tmp/film 640x360 [--all]      Q=0..3 графика сапасы
G=${GODOT:-godot}; D=$3/$1; cd "$(dirname "$0")/../.."; mkdir -p "$D/x"
VK_ICD_FILENAMES=${VK_ICD_FILENAMES:-/usr/share/vulkan/icd.d/lvp_icd.json} XDG_DATA_HOME=$D/x timeout 400 xvfb-run -a -s "-screen 0 1280x720x24" $G --path . --windowed --resolution ${4:-640x360} --audio-driver Dummy --fixed-fps 30 res://world/world.tscn -- --auto=suiet --from=$1 --one --pics --q=${Q:-0} --every=$2 --out=$D --windowed $5 > $D/log.txt 2>&1
