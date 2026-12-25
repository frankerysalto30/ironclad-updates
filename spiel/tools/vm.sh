#!/bin/bash
# vm.sh out args…
o=$1; shift; cd "$(dirname "$(readlink -f "$0")")/.." && mkdir -p .ausgabe; rm -f .ausgabe/${o}_*.png
timeout 58 xvfb-run -a -s "-screen 0 640x360x24" godot --audio-driver Dummy --windowed --resolution 640x360 res://tests/_vm.tscn -- out=$o "$@" 2>&1 | grep -E "SCRIPT|ERROR: [^0-9]" | head -5
cd .ausgabe; montage ${o}_*.png -geometry +2+2 -tile 4x $o.jpg
