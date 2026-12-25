# IRONCLAD: Terminal. Anleitung für jede KI

Du arbeitest an einem fertigen, spielbaren Ego-Shooter in Godot 4.8. Der Auftraggeber wechselt zwischen verschiedenen KI-Modellen. **Dieses Repository ist das gemeinsame Gedächtnis.** Was hier nicht steht, weiß die nächste KI nicht.

## Zuerst lesen, in dieser Reihenfolge
1. [docs/STAND.md](docs/STAND.md): was online ist, was halb fertig ist, was als Nächstes kommt
2. [docs/WUENSCHE.md](docs/WUENSCHE.md): was der Auftraggeber will und was entschieden ist
3. [docs/TECHNIK.md](docs/TECHNIK.md): Aufbau, Werkzeuge, Tests und Fallen
4. [docs/VERLAUF.md](docs/VERLAUF.md): was bisher gemacht wurde, neueste Einträge oben
5. [docs/VEROEFFENTLICHEN.md](docs/VEROEFFENTLICHEN.md): nur wenn ein Update an die Spieler gehen soll

## Aufbau des Repos
- `spiel/`: das komplette Godot-Projekt mit Skripten, Shadern, Assets, Tests und Werkzeugen
- `docs/`: die Dokumentation und Lizenzen
- `version.json` und `patch-N.pck` in der obersten Ebene: **das Update-System der Spieler.** Nie von Hand ändern, verschieben, umbenennen oder löschen. Das Spiel lädt genau diese Dateien vom Zweig `main`.

## Regeln
1. Sprich und schreibe Deutsch, auch in Spieltexten, Commits und Dokumentation. Antworte dem Auftraggeber einfach und kurz, ohne Fachsprache.
2. Dieses Repo ist **öffentlich**. Keine Zugangsdaten, Namen, E-Mail-Adressen oder privaten Chats hineinschreiben. Wünsche nur sinngemäß festhalten.
3. Ein Push auf `main` ändert das Spiel der Spieler nicht, solange `version.json` gleich bleibt. Ein Update veröffentlichst du nur mit `spiel/tools/veroeffentlichen.sh` und nur, wenn der Auftraggeber es möchte.
4. Größere Arbeit kommt auf einen eigenen Zweig und erst nach `main`, wenn `spiel/tools/pruefen.sh` durchläuft. `main` bleibt immer lauffähig.
5. Behaupte nichts, was du nicht geprüft hast. Konntest du etwas nicht testen, schreib „ungetestet“ dazu.
6. Neue Assets nur mit freier Lizenz (CC0, CC BY, MIT, OFL), eingetragen in [docs/LIZENZEN.md](docs/LIZENZEN.md). Keine echten Marken, Waffen- oder Firmennamen und keine Inhalte aus anderen Spielen.
7. Keine alten Einträge im Verlauf löschen oder umschreiben, keine Historie überschreiben (kein `push --force`).

## Übergabe: am Ende jeder Sitzung Pflicht
Auch wenn du mitten in der Arbeit aufhören musst:
1. [docs/STAND.md](docs/STAND.md) auf den neuen Stand bringen: fertig, halb fertig (mit Zweig), bekannte Fehler, nächster Schritt.
2. Oben in [docs/VERLAUF.md](docs/VERLAUF.md) einen Eintrag nach der Vorlage dort ergänzen, mit deinem Modellnamen.
3. Neue Wünsche oder Entscheidungen in [docs/WUENSCHE.md](docs/WUENSCHE.md), neue Technik oder Fallen in [docs/TECHNIK.md](docs/TECHNIK.md) eintragen.
4. Committen und pushen. Halb Fertiges auf einen Zweig, nicht nach `main`. Die Dokumente STAND und VERLAUF gehören trotzdem auch nach `main`, denn dort schaut die nächste KI zuerst.

Kannst du nicht selbst pushen, gib dem Auftraggeber die geänderten Dateien vollständig aus und nenne ihren Pfad im Repo.

## Schnellstart
```
git clone --depth 1 --no-single-branch https://github.com/frankerysalto30/ironclad-updates
cd ironclad-updates/spiel
tools/einrichten.sh     # prüft Godot 4.8 und importiert die Assets
tools/pruefen.sh        # alle Pflichttests ohne Bildschirm
godot --path .          # Spiel starten
```
