#!/bin/bash
# wx.sh WxH args… : Wetter- und Stilbilder nach .ausgabe/wx_<tag><look>.jpg
r=$1; shift; cd "$(dirname "$(readlink -f "$0")")/.." && mkdir -p .ausgabe; timeout ${TO:-100} xvfb-run -a -s "-screen 0 ${r}x24" godot --audio-driver Dummy --windowed --resolution $r --fixed-fps 20 res://tests/_wx.tscn -- "$@" 2>&1 | grep -E "SCRIPT|SHADER|shot|rror:" -A2 | grep -v leaked| head -12
