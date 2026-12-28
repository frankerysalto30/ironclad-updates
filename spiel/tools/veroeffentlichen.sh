#!/bin/bash
# veroeffentlichen.sh N "Beschreibung" [--hochladen]
# Ohne --hochladen wird das Update nur gebaut und mit dem echten Startpaket getestet. Mit --hochladen bekommen es ALLE Spieler beim nächsten Start.
# Arbeitet auf dem Zweig main dieses Repos. version.json und patch-N.pck liegen in der obersten Ebene, dort sucht das Spiel.
set -e; cd "$(dirname "$(readlink -f "$0")")/.."; R=$PWD; n=$1; d=$2; U=$(readlink -f ..)
stop(){ echo "ABBRUCH: $*"; exit 1; }
[[ "$n" =~ ^[0-9]+$ ]] && [ -n "$d" ] || stop 'Aufruf: spiel/tools/veroeffentlichen.sh N "Beschreibung" [--hochladen]'
alt=$(python3 -c "import json;print(json.load(open('$U/version.json'))['version'])"); [ "$n" = $((alt+1)) ] || stop "online ist Version $alt, die nächste ist $((alt+1))"
grep -q "^## Version $n\b" "$U/docs/VERLAUF.md" || stop "docs/VERLAUF.md hat noch keinen Abschnitt '## Version $n'"
if [ "$3" = "--hochladen" ]; then
 [ "$(git branch --show-current)" = main ] || stop "Veröffentlicht wird nur vom Zweig main"
 [ -z "$(git status --porcelain)" ] || stop "Es gibt uneingecheckte Änderungen, erst committen"
 git fetch -q origin main; git merge-base --is-ancestor origin/main HEAD || stop "main auf GitHub ist neuer, erst git pull"
fi
python3 tools/ausschluss.py || stop "Diese Dateien kämen nie beim Spieler an, siehe docs/TECHNIK.md, Abschnitt Grundpaket"
[ -f .ausgabe/basis/IRONCLAD.pck ] || tools/basis.sh
cp scripts/boot.gd .ausgabe/boot.alt; fertig=; T=$(mktemp -d); trap '[ -n "$fertig" ] || cp "$R/.ausgabe/boot.alt" "$R/scripts/boot.gd"; rm -rf "$T"' EXIT
sed -i "s/const VERSION := [0-9]*/const VERSION := $n/" scripts/boot.gd
godot --headless --export-release Start "$T/p.exe" 2>&1 | grep -E "^ERROR" || true; [ -f "$T/p.pck" ] || stop "Export hat kein Paket erzeugt (Exportvorlagen da?)"
s=$(stat -c %s "$T/p.pck"); echo "Paket: $((s/1000000)) MB"; [ $s -lt 99000000 ] || stop "größer als 99 MB, GitHub nimmt höchstens 100"
h=$(sha256sum "$T/p.pck" | cut -d' ' -f1)
# Vorabtest: das Startprogramm mit altem Startpaket muss das Update laden und ohne Skriptfehler starten
D="$T/daten/godot/app_userdata/IRONCLAD- Terminal"; mkdir -p "$D"; cp "$T/p.pck" "$D/patch.pck"; echo "{\"version\":$n,\"sha256\":\"$h\"}" > "$D/patch.json"
(cd .ausgabe/basis; XDG_DATA_HOME="$T/daten" timeout 60 ./IRONCLAD-Start.x86_64 --headless --quit-after 900 2>&1 | grep -E "SCRIPT|Version" | tee "$T/log") || true
grep -q "Version $n bereit" "$T/log" && ! grep -q SCRIPT "$T/log" || stop "Vorabtest nicht bestanden, nichts hochgeladen"
[ "$3" = "--hochladen" ] || { cp "$T/p.pck" .ausgabe/patch-$n.pck; echo "Gebaut und getestet: .ausgabe/patch-$n.pck. Nichts hochgeladen."; exit 0; }
cd "$U"; for f in patch-*.pck; do [ "$f" = "patch-$alt.pck" ] || rm -f "$f"; done # die vorige Fassung bleibt, solange GitHub noch die alte version.json ausliefert
cp "$T/p.pck" patch-$n.pck
printf '{\n  "version": %d,\n  "url": "https://raw.githubusercontent.com/frankerysalto30/ironclad-updates/main/patch-%d.pck",\n  "sha256": "%s"\n}\n' $n $n $h > version.json
git add -A; git commit -qm "Update $n: $d"; fertig=1; git push -q origin HEAD:main; echo "Hochgeladen, prüfe den Download"
echo "GitHub liefert bis zu 5 Minuten lang die alte Fassung, der Test wartet darauf"; sleep 60; for i in 1 2 3 4 5 6 7; do (cd "$R/.ausgabe/basis"; rm -rf "$T/d2"; XDG_DATA_HOME="$T/d2" timeout -s INT 90 ./IRONCLAD-Start.x86_64 --headless --quit-after 6000 2>&1 | grep Version) | tee "$T/l2" || true; grep -q "Version $n bereit" "$T/l2" && ok=1 && break; sleep 60; done
[ -n "$ok" ] || stop "Hochgeladen, aber der Download-Test liefert noch nicht Version $n. In ein paar Minuten wiederholen (GitHub liefert manchmal kurz die alte version.json)."
echo "Version $n ist online und geprüft."
