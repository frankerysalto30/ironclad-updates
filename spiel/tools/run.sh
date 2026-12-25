#!/bin/bash
cd "$(dirname "$(readlink -f "$0")")/.." && mkdir -p .ausgabe; s=$1; r=$2; shift 2; b=$(basename $s .gd)
printf '[gd_scene load_steps=2 format=3]\n[ext_resource type="Script" path="res://%s" id="1"]\n[node name="T" type="Node3D"]\nscript = ExtResource("1")\n' "$s" > tests/_$b.tscn
[ -z "$NOIMP" ] && godot --headless --import 2>&1 | grep -A2 -E 'SCRIPT ERROR|SHADER ERROR' | head -30
e=$(for f in scripts/*.gd $s; do godot --headless --check-only -s $f 2>&1 | grep -A2 'Parse Error' & done; wait); [ -n "$e" ] && { echo "$e" | sort -u | head -40; exit 1; }
timeout ${TO:-60} xvfb-run -a -s "-screen 0 ${r}x24" godot --rendering-method forward_plus --audio-driver Dummy --windowed --resolution $r res://tests/_$b.tscn "$@" > .ausgabe/$b.log 2>&1; grep -vE 'Vulkan|Godot Engine|^$|V-Sync|ObjectDB|resources still|Leaked inst|utilities.cpp:56|PagedAlloc|paged_alloc|never freed|~ShaderRD|XDG|RID alloc' .ausgabe/$b.log | head -${LN:-40}
