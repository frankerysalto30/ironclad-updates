#!/bin/bash
cd "$(dirname "$(readlink -f "$0")")/.." && mkdir -p .ausgabe; rm -f .ausgabe/show_*.png
timeout 58 xvfb-run -a -s "-screen 0 960x480x24" godot --audio-driver Dummy --windowed --resolution 960x480 res://tests/_show.tscn -- "$@" 2>&1 | grep -E "SCRIPT|SHADER|show.gd|error"
cd .ausgabe; montage show_*.png -tile 2x -geometry +2+2 show.jpg
