#!/bin/bash
# bt.sh WxH tag args... : rendert Gefecht
r=$1; tag=$2; shift 2; cd "$(dirname "$(readlink -f "$0")")/.." && mkdir -p .ausgabe
timeout ${TO:-100} xvfb-run -a -s "-screen 0 ${r}x24" godot --rendering-method forward_plus --audio-driver Dummy --windowed --resolution $r --fixed-fps ${F:-12} res://tests/_battle.tscn -- tag=$tag "$@" > .ausgabe/bt_$tag.log 2>&1
grep -E "ERROR|bot |frame ms|shot|t=|at:|\[0\]" .ausgabe/bt_$tag.log | grep -vE "XDG|V-Sync|ObjectDB|leaked|RID" | head -${LN:-12} | cut -c1-220
