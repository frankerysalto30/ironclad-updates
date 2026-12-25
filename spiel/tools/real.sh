cd "$(dirname "$(readlink -f "$0")")/.." && mkdir -p .ausgabe; timeout 45 godot --audio-driver Dummy res://tests/_real.tscn > .ausgabe/real_$1.log 2>&1 &
for i in $(seq 60); do grep -q "maintrue" .ausgabe/real_$1.log 2>/dev/null && break; sleep .5; done; sleep 1
c(){ xdotool mousemove $1 $2; sleep .6; xdotool click 1; sleep .8; }
c 175 239; grep -q playtrue .ausgabe/real_$1.log || echo "kein play"
xdotool mousemove 200 390; sleep .3; for y in 318 310 326; do grep -q SPIEL .ausgabe/real_$1.log || c 160 $y; done; sleep 3
for i in 1 2 3 4 5; do xdotool mousemove_relative 20 5; sleep .3; done; sleep 1; pkill -P $$ godot
grep -vE "Vulkan|Godot E|XDG|^$" .ausgabe/real_$1.log | tail -9 | cut -c1-200
