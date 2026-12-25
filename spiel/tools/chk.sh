#!/bin/bash
# prüft Skripte; ersetzt nicht ableitbare := durch =
cd "$(dirname "$(readlink -f "$0")")/.." && mkdir -p .ausgabe
for i in $(seq 1 25); do
 o=$(for f in "$@"; do godot --headless --check-only -s $f 2>&1 | grep -A1 'Parse Error' & done; wait)
 l=$(echo "$o" | grep -A1 'Cannot infer' | grep -oE 'res://[^:]+:[0-9]+' | sort -u)
 [ -z "$l" ] && { echo "$o" | sort | uniq | head -30; break; }
 for x in $l; do f=${x#res://}; sed -i "${f##*:}s/:=/=/" ${f%%:*}; done
done
