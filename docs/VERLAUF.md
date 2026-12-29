# Verlauf

Neueste Einträge oben. Jede KI ergänzt am Ende ihrer Sitzung einen Eintrag. Ein Update braucht die Überschrift `## Version N`, sonst bricht das Werkzeug zum Veröffentlichen ab.

**Vorlage**
```
## Version N oder kurzer Titel (Datum, Modellname)
- Was ist neu oder geändert, aus Sicht des Spielers
- Technik: wichtige Dateien, neue Tests
- Geprüft: was wirklich gelaufen ist. Ungetestet: was offen bleibt
- Zweig, falls noch nicht auf main
```

---

## Überleben und Oberfläche (29.12.2026, Codex)
- Drei Spielerabschüsse mit höchstens fünf Sekunden Abstand bringen allen 100 $ pro Dreiergruppe. Wellen haben feste Vorhuten und eine Vorschau. Die letzten zwei Gegner blinken auf der Minikarte auf.
- In der laufenden Welle kostet die Rückkehr eines gefallenen Mitspielers 1.800 $. Ohne Kauf bleibt der Wiedereinstieg zur nächsten Welle kostenlos. Für 500 $ kann man die Munition aller lebenden Spieler auffüllen.
- Schnellzugriff im Hauptmenü, klarer Tastaturfokus, überarbeitete Anzeigen für Leben und Munition, Zeit und nächste Gegner im Shop, Schnellkauf und Preisinfos.
- Technik in survival.gd, sv_events.gd, game.gd, main.gd und hud.gd. Neue Tests in einsatz.gd und mp.gd. Code zuerst auf `ueberleben-einsatzzentrale`. Keine Änderung am Wetterzweig oder an den ausgelieferten Dateien.
- Geprüft mit Godot 4.8 unter Linux. Alle 14 Prüfszenen bestanden. Zwei lokale Instanzen bestätigten Teammunition, Serienprämie, Rettung und Restgeld. Menüs und HUD separat gerendert. Windows, Internet, Klang, tatsächliche Spielbalance und Bildrate auf Hardware ungetestet.

## Version 20 (28.12.2026, Claude Opus 5.6)
- Überleben mit Freunden: keine Bots mehr im eigenen Team, nur die echten Spieler. Der Gastgeber kann im Raum auf „Zwei von Anfang an“ umstellen. Trupps an der Kaufstation bleiben ein freiwilliger Kauf. Allein spielt man wie bisher mit zwei Soldaten.
- Technik: `cfg.squad` im Raum, `_first_squad` in `game.gd`. Test: `mp.sh ID 2 mode=2 squad=0`.
- Geprüft: beide Einstellungen mit zwei Spielen auf einem Rechner. Ungetestet: ob die Wellen zu zweit ohne Bots fair sind, die Gegnerzahl ist unverändert.

## Version 19 (28.12.2026, Claude Opus 5.6)
- Mehrspielerraum: Mit Mitspielern rutschten der Startknopf und die Beschreibung der Spielvariante unten aus dem Bild. Jetzt stehen links Code, Spieler und Startknopf, rechts die Regeln. Gäste sehen jetzt auch die gewählte Variante mit Beschreibung.
- Technik: `_p_mp`, `_p_room`, `_choose` in `main.gd`, neuer Test `_raum` (prüft alle Menüelemente im Bild). `mp.sh` klickt jetzt den echten Startknopf.
- Geprüft: 1 bis 4 Spieler, alle Modi und Varianten, Start mit zwei und vier Spielen auf einem Rechner. Ungetestet: übers Internet.
- Das unfertige Grafik-Update ist nicht enthalten.

## Projekt für alle KI-Modelle geöffnet (25.12.2026, Claude Opus 5.6)
- Quellprojekt, Werkzeuge und Dokumentation liegen jetzt in diesem Repo. Am Spiel selbst wurde nichts geändert.
- Werkzeuge laufen aus jedem Ordner. Neu: `einrichten.sh`, `pruefen.sh`, `basis.sh`, `veroeffentlichen.sh`, `ausschluss.py`.

## Grafik-Update, unfertig (25.12.2026, Claude Opus 5.6)
- Zweig `update-19-unfertig`: Unwetter, nasse Flächen, Sonnenstrahlen, Bildstile. Offene Punkte in STAND.md. Pausiert auf Wunsch des Auftraggebers.

## Version 18 (25.12.2026, Claude Opus 5.6)
- Überleben: Beutestücke, Versorgungskisten, Aufträge jede dritte Welle, zehn Verbesserungskarten, Sonderwellen ab Welle 8, neue Gegner Sanitäter und Phantom.
- Enterhaken zieht zuverlässiger auf Dachkanten.
- Technik: `sv_events.gd`, Test `_evt`. Geprüft: Überleben allein und zu zweit, Download von GitHub.

## Version 17 (25.12.2026, Claude)
- Soldatenakte mit Statistiken, 23 Medaillen, 26 Erfolge, Prestige ab Stufe 25, Leuchtspuren und Abschusseffekte.
- Spezialausrüstung auf `E`: Enterhaken, Schubdüse, Stimulanz, Herzschlagsensor, Schockwelle, Lockvogel, Nachschub.
- Technik: `record.gd`, `special.gd`, Tests `_rec`, `_kfx`, `_spec`.

## Version 16 (25.12.2026, Claude)
- 17 mischbare Spielvarianten, eigene Regeln, täglicher Einsatz, frei belegbare Tasten, Fadenkreuz und Anzeigen anpassbar.
- Technik: `mutators.gd`, Tests `_keys`, `_daily`.

## Version 15 (25.12.2026, Claude)
- Kampagne „Operation Eisenwolf“ mit sieben Missionen, Kontrollpunkten, Schleichen, Fundstücken und Sternen.
- Technik: `campaign.gd`, `missions.gd`, Tests `_camp`, `_cflow`.

## Version 14 (25.12.2026, Claude)
- Realistischere Funken, Einschläge und Explosionen, neutralere Waffenfarben.

## Version 13 (24.12.2026, Claude)
- Letzter Abschuss als Wiederholung, Aufträge und Waffenränge, bessere Waffenansicht. Technik: `replay.gd`, `orders.gd`.

## Version 12 (24.12.2026, Claude)
- Zwei neue Karten, Altstadt und Frostlager, mit Kartenauswahl. Bessere Beleuchtung.

## Version 11 (24.12.2026, Claude)
- Sieben neue Waffen, vier neue Modi, vier klar getrennte Schwierigkeitsstufen.

## Version 10 (24.12.2026, Claude)
- Hochwertigere Grafik: Licht, runde Waffen, Umgebung.

## Version 9 (24.12.2026, Claude)
- Großer Überlebensmodus: Gegnerarten, Kaufstationen, Abschussserien und Trupps.

## Version 8 (24.12.2026, Claude)
- Spielgefühl, Trefferwirkung, Tarnungen und Uniformen.

## Version 7 (24.12.2026, Claude)
- Schwarzes zweites Fadenkreuz aus allen Visieren entfernt. Aufsätze und drei speicherbare Klassen.

## Version 6 (24.12.2026, Claude)
- Update-Adresse fest eingebaut. Vorher startete das Spiel ohne `update.txt` still die alte Version.

## Version 5 (24.12.2026, Claude)
- Mehrspieler mit Raumcode: zusammen, gegeneinander, Überleben im Team, 1 gegen 1.

## Version 4 (24.12.2026, Claude)
- Gegner waren nach dem ersten Wiedereinstieg unverwundbar, weil ihre Trefferzonen liegen blieben. Klasseneditor im Gefecht, Sofort-Einstieg mit `F`, Sprint zum Umschalten.

## Versionen 1 bis 3 (24.12.2026, Claude)
- Erste spielbare Fassung mit 20 Waffen, Hafenkarte, drei Modi und Bots. Maus repariert (ein unsichtbares Menüelement fing die Bewegung ab). Automatische Updates über GitHub.
