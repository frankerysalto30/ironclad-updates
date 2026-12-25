#!/bin/bash
# Testlauf eines Modus: md.sh modus sekunden [diff]
cd "$(dirname "$(readlink -f "$0")")/.." && mkdir -p .ausgabe; timeout 58 godot --headless --fixed-fps 60 res://tests/_battle.tscn -- map=${M:-0} mode=$1 t=$2 diff=${3:-1} human=1 perf=1 seed=${4:-3} > .ausgabe/md${M:-0}_$1.txt 2>&1
echo "== Karte ${M:-0} Modus $1"; grep -cE 'SCRIPT ERROR|Invalid' .ausgabe/md${M:-0}_$1.txt; grep -A1 'SCRIPT ERROR' .ausgabe/md${M:-0}_$1.txt | sort | uniq -c | sort -rn | head -4; grep -E '^t=|PERF' .ausgabe/md${M:-0}_$1.txt | cut -c1-200 | tail -5
