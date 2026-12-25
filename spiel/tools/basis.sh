#!/bin/bash
# basis.sh : baut die Testumgebung für Updates nach .ausgabe/basis (Startprogramm, Grundpaket, echtes altes Startpaket)
# Das Grundpaket entsteht aus dem aktuellen Projekt. Beim Spieler liegt das Grundpaket der Version 2.
set -e; cd "$(dirname "$(readlink -f "$0")")/.."; B=.ausgabe/basis; rm -rf $B; mkdir -p $B/x
godot --headless --export-release Linux $B/x/IRONCLAD.x86_64 2>&1 | grep -E "^ERROR" || true
mv $B/x/IRONCLAD.pck $B/IRONCLAD.pck; mv $B/x/IRONCLAD.x86_64 $B/IRONCLAD-Start.x86_64; rm -r $B/x; cp tools/startpaket/IRONCLAD-Start.pck $B/; ls -la $B
