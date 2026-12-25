#!/bin/bash
# einrichten.sh : prüft die Umgebung und importiert alle Assets (beim ersten Mal einige Minuten)
cd "$(dirname "$(readlink -f "$0")")/.." && mkdir -p .ausgabe; f=0
v=$(godot --version 2>/dev/null) || { echo "FEHLT: godot 4.8 im PATH, siehe docs/TECHNIK.md"; exit 1; }
case $v in 4.8.stable*) echo "ok    Godot $v";; *) echo "ACHTUNG Godot $v, das Projekt nutzt 4.8 stable";; esac
T="${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates/4.8.stable"
[ -e "$T/linux_release.x86_64" ] && echo "ok    Exportvorlagen" || echo "FEHLT Exportvorlagen in $T (nur zum Veröffentlichen nötig)"
for p in xvfb-run montage python3 zip; do command -v $p >/dev/null && echo "ok    $p" || echo "FEHLT $p (für Bilder und Tests)"; done
echo "Assets werden importiert"; godot --headless --import > .ausgabe/import.log 2>&1; grep -E "SCRIPT ERROR|Parse Error" -A2 .ausgabe/import.log | head; [ -d .godot/imported ] && echo "fertig, $(ls .godot/imported | wc -l) Dateien importiert"
