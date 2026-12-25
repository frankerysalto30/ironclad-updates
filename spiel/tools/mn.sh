#!/bin/bash
r=$1; shift; cd "$(dirname "$(readlink -f "$0")")/.." && mkdir -p .ausgabe; l=.ausgabe/mn_$1.log
timeout ${TO:-58} xvfb-run -a -s "-screen 0 ${r}x24" godot --rendering-method forward_plus --audio-driver Dummy --windowed --resolution $r res://tests/_menu.tscn -- "$@" > $l 2>&1
grep -E "ERROR|shot|ready|at:|\[0\]" $l | grep -vE "XDG|V-Sync|ObjectDB|leaked|RID" | head -14 | cut -c1-200
