#!/bin/bash
# parallel: par.sh WxH "extra" view view ...
r=$1; x=$2; shift 2; cd "$(dirname "$(readlink -f "$0")")/.." && mkdir -p .ausgabe; godot --headless --import 2>&1 | grep -A3 -E 'SCRIPT ERROR|SHADER ERROR' | head -20
i=0; for v in "$@"; do (cp tests/map.gd tests/map$i.gd; NOIMP=1 TO=170 tools/run.sh tests/map$i.gd $r -- $x $v; rm -f tests/map$i.gd tests/_map$i.tscn) & i=$((i+1)); done; wait
