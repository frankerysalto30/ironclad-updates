#!/bin/bash
# mp.sh ID N args… : N Prozesse
id=$1; n=$2; shift 2; cd "$(dirname "$(readlink -f "$0")")/.." && mkdir -p .ausgabe; rm -f .ausgabe/code_$id
for i in $(seq 0 $((n-1))); do r=c$i; [ $i = 0 ] && r=h
timeout ${TO:-55} godot --headless --resolution 1920x1080 --max-fps 60 res://tests/_mp.tscn -- role=$r id=$id n=$n "$@" > .ausgabe/mp_${id}_$r.log 2>&1 & done; wait
cat .ausgabe/mp_${id}_*.log | grep -E "^\[|ERROR|\[0\]" | grep -v "resources still" | cut -c1-${W:-420} | awk '!s[$0]++' | head -${LN:-40}
