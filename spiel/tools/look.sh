#!/bin/bash
# look.sh WxH args…  (v=0-1 q=1 n=0 x=0 f=6 tag=a)
r=$1; shift; cd "$(dirname "$(readlink -f "$0")")/.." && mkdir -p .ausgabe
timeout ${TO:-58} xvfb-run -a -s "-screen 0 ${r}x24" godot --rendering-method forward_plus --audio-driver Dummy --windowed --resolution $r res://tests/_look.tscn -- "$@" 2>&1 | grep -E "SCRIPT|shot|look.gd|SHADER|error" | head -20
