#!/bin/bash
# Сюжет көріністерін қатар ойнатады (суретсіз, тез).
# GODOT=godot tools/check/story.sh home:--one "gorge:--one --rough" shore:--all
G=${GODOT:-godot}; T=${TMPDIR:-/tmp}/aidahar; cd "$(dirname "$0")/../.."
name() { q=${1%%:*}; f=${1#*:}; [ "$f" = "$1" ] && f=; n=$q${f// /}; }
for a in "$@"; do name "$a"; (mkdir -p $T/$n; XDG_DATA_HOME=$T/$n timeout 110 $G --headless --fixed-fps 30 --path . res://world/world.tscn -- --auto=suiet --from=$q $f --windowed > $T/$n.log 2>&1; echo "exit $?" >> $T/$n.log) & done; wait
bad=0
for a in "$@"; do name "$a"; echo "== $n"; grep -E "ДҰРЫС|ҚАТЕ|НӘТИЖЕ|белгі|SCRIPT|exit" $T/$n.log | grep -v "at exit" | tail -40
  # Скрипт құласа, бот «бәрі дұрыс» деп шығып кетуі мүмкін: оны да қате деп санаймыз
  if ! grep -q "ДҰРЫС" $T/$n.log || grep -qE "ҚАТЕ|SCRIPT ERROR|SHADER ERROR" $T/$n.log || ! grep -q "^exit 0" $T/$n.log; then bad=$((bad+1)); echo "  !! $n өтпеді"; fi; done
[ $bad = 0 ] && echo "ЖАЛПЫ: бәрі өтті ($#)" || { echo "ЖАЛПЫ: $bad өтпеді, барлығы $#"; exit 1; }
