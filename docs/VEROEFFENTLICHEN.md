# Ein Update an die Spieler geben

**Nur, wenn der Auftraggeber das möchte.** Jeder Spieler bekommt es beim nächsten Start automatisch.

## So funktioniert es
1. Spieler starten `IRONCLAD-Start.exe`. Daneben liegen `IRONCLAD.pck` (großes Grundpaket der Version 2 mit den meisten Assets) und `IRONCLAD-Start.pck`.
2. `scripts/boot.gd` liest `version.json` vom Zweig `main` dieses Repos.
3. Ist die Version neuer, lädt es `patch-N.pck`, prüft die SHA-256-Summe und legt das Paket über das Grundpaket.
4. Kommt ein Update zweimal nicht bis ins Menü, verwirft das Spiel es und startet die alte Fassung.

Ein Patch enthält immer **alles seit Version 2**, nicht nur die letzte Änderung.

## Ablauf
1. Arbeit nach `main` übernehmen, in `docs/VERLAUF.md` einen Abschnitt `## Version N` schreiben, `docs/STAND.md` anpassen, committen.
2. `spiel/tools/pruefen.sh` muss durchlaufen. Für Mehrspieler zusätzlich `mp.sh`, siehe [TECHNIK.md](TECHNIK.md).
3. Probelauf, lädt nichts hoch:
   ```
   spiel/tools/veroeffentlichen.sh 19 "Kurze Beschreibung"
   ```
4. Veröffentlichen:
   ```
   spiel/tools/veroeffentlichen.sh 19 "Kurze Beschreibung" --hochladen
   ```
   Das Werkzeug setzt die Versionsnummer, baut das Paket, testet es mit einem echten alten Startpaket, lädt hoch und prüft den Download.
5. Dem Auftraggeber schreiben: welche Version online ist, was neu ist, dass er `IRONCLAD-Start.exe` neu starten soll. Mitspieler brauchen dieselbe Version.

## Grenzen
- GitHub nimmt höchstens 100 MB pro Datei. Version 18 hat 79 MB. Neue Assets also sparsam, Texturen klein.
- Pushes über etwa 100 MB auf einmal können abbrechen. Große Mengen neuer Assets auf mehrere Commits verteilen und einzeln pushen.
- Jedes Update vergrößert die Historie des Repos um rund 75 MB. Ab etwa 4 GB sollte ein anderer Ablageort her, zum Beispiel GitHub Releases. `version.json` muss trotzdem hier bleiben.
- GitHub liefert `version.json` bis zu fünf Minuten lang noch in der alten Fassung aus. Deshalb bleibt das vorige `patch-N.pck` immer eine Version lang liegen, sonst liefe die alte Fassung ins Leere (so passiert bei Version 19, ein paar Minuten lang).
- Etwas kaputt veröffentlicht? Nicht zurücksetzen, sondern die Korrektur als nächste Version herausgeben. Spieler laden nur höhere Nummern.

## Komplettes Paket für neue Spieler
Wer noch nichts hat, braucht einmal das große Paket (rund 480 MB als ZIP). Es ist zu groß für dieses Repo, der Auftraggeber hat es als `IRONCLAD-Komplett.zip`. Neu bauen geht so, in `spiel/`:
```
mkdir -p .ausgabe/voll && godot --headless --export-release Windows .ausgabe/voll/IRONCLAD.exe
cd .ausgabe/voll && mv IRONCLAD.exe IRONCLAD-Start.exe && cp ../../tools/startpaket/IRONCLAD-Start.pck .
```
Das so gebaute Paket ist unter Windows ungetestet.
