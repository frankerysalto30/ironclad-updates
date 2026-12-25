#!/bin/bash
# kd.sh mode t : simulierter Durchschnittsspieler auf allen vier Stufen, je 2 Startwerte
cd "$(dirname "$(readlink -f "$0")")/.." && mkdir -p .ausgabe
for sd in ${S:-3 8}; do for d in 0 1 2 3; do
timeout 170 godot --headless --fixed-fps 60 res://tests/_battle.tscn -- mode=${1:-0} t=${2:-240} seed=$sd diff=$d human=1 map=${3:-0} > .ausgabe/kd_${sd}_$d.log 2>&1 & done; wait; done
for d in 0 1 2 3; do cat .ausgabe/kd_*_$d.log | python3 -c "
import re,sys
L=[l for l in sys.stdin]; print('Stufe $d', 'Fehler', sum('SCRIPT' in l for l in L), end=' ')
k=dd=0; P=None
for l in L+['ENDE']:
    m=re.search(r't=(\d+) teams=\[(.*?)\].*player k(\d+) d(\d+)',l)
    if m:
        if P and int(m[1])<int(P[1]): k+=int(P[3]);dd+=int(P[4]);print('Teams',P[2],end=' ')
        P=m
k+=int(P[3]);dd+=int(P[4]);print('Teams',P[2],'K',k,'D',dd,'KD %.2f'%(k/max(dd,1)))"; done
