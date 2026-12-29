#!/bin/bash
# pruefen.sh : Pflichtprüfung vor jeder Übergabe und Veröffentlichung (etwa 2 bis 4 Minuten, ohne Grafikkarte)
cd "$(dirname "$(readlink -f "$0")")/.." && mkdir -p .ausgabe; bad=0
o=$(tools/chk.sh scripts/*.gd); [ -n "$o" ] && { echo "$o"; echo "Skriptfehler, Abbruch"; exit 1; }; echo "ok    Skripte"
T=(${@:-raum resp up4 att surv shopkey rp ord keys daily rec spec evt einsatz}); n=0
for t in "${T[@]}"; do [ -e tests/_$t.tscn ] || continue
 (timeout 170 godot --headless --fixed-fps 60 res://tests/_$t.tscn > .ausgabe/t_$t.log 2>&1; echo $? > .ausgabe/t_$t.rc) & n=$((n+1)); [ $((n%3)) = 0 ] && wait; done; wait
for t in "${T[@]}"; do [ -e tests/_$t.tscn ] || continue; e=$(grep -cE "SCRIPT ERROR|^FEHLER [^G]" .ausgabe/t_$t.log); r=$(cat .ausgabe/t_$t.rc)
 if [ "$e" = 0 ] && [ "$r" = 0 ]; then echo "ok    $t"; else bad=1; echo "FEHLER $t (Ende $r, $e Meldungen), siehe .ausgabe/t_$t.log"; fi; done
exit $bad
