# Stand

> **Dies ist der Zweig `update-19-unfertig`.** Er enthält das unfertige Grafik-Update und ist nicht veröffentlicht.

Zuletzt geändert: 28.12.2026, Claude Opus 5.6

## Online bei den Spielern
**Version 19** (28.12.2026): Fehlerkorrektur im Mehrspielerraum. Quellstand: `main`, Commit „Update 19“.

## In Arbeit
**Das Grafik-Update ist unfertig und nicht veröffentlicht.** Es liegt auf dem Zweig `update-19-unfertig` (der Name stammt von früher, die Nummer 19 ging an eine Fehlerkorrektur). Der Auftraggeber hat die Arbeit am Spiel am 25.12.2026 pausiert. **Erst weitermachen, wenn er es sagt.**

Schon eingebaut:
- Spielvariante „Unwetter“ (`scripts/weather.gd`): Gewitter mit Blitzen am Hafen, Sandsturm in der Altstadt, Schneesturm im Frostlager. Auch als Sonderwelle im Überleben.
- Regennasse Flächen mit Ringen, feinere Oberflächen aus der Nähe (`shaders/env.gdshader`)
- Sonnenstrahlen, Linsenflecken, Regentropfen auf der Linse und sechs Bildstile (`shaders/post.gdshader`, Einstellungen unter Grafik)

Noch zu tun:
- [ ] Schneesturm: Flocken nah an der Kamera sind viel zu groß und wirken wie weiße Balken. Kleiner, durchsichtiger, mehr Abstand zur Kamera.
- [ ] Himmel in Gewitter und Schneesturm ist zu hell und zu klar, er braucht dichte Wolken oder mehr Nebel.
- [ ] Sandsturm nach der letzten Änderung (Himmel, Ausrichtung der Körner) noch einmal ansehen.
- [ ] Regenringe, Sonnenstrahlen, alle Bildstile und die neuen Einstellungen im Menü ansehen. Die Bildstile sind noch nie gerendert worden.
- [ ] Bilder dazu: `tools/wx.sh 960x540 map=0 mu=sturm tag=a`, mit `look=0-1-2-3-4-5` alle Bildstile, vorher `export TO=170`.
- [ ] `tools/pruefen.sh`, Mehrspieler und Überleben mit Unwetter, danach Bildrate prüfen lassen.
- [ ] Danach nach `main` übernehmen und als nächste freie Version veröffentlichen.

## Ideen für danach
- Figuren im Nahbereich weiter verbessern (Stoff, Haut, Gesichter)
- Mehr Missionen, neue Karte, weitere Sonderwellen
- Rückmeldungen zu Balance und Klang einarbeiten

## Nie getestet
Bisher lief alles auf einem Linux-Rechner ohne Grafikkarte und ohne Lautsprecher. Offen sind daher:
- die Windows-EXE selbst und die Bildrate auf einer echten Grafikkarte
- wie das Spiel klingt
- Mehrspieler über das echte Internet (nur mehrere Spiele auf einem Rechner, auch mit verzögerter Leitung)
- ob Missionen und Überlebenswellen Spaß machen und fair sind

Der Auftraggeber spielt unter Windows. Seine Eindrücke sind der wichtigste Test.

## Bekannte Schwächen
- Der Enterhaken findet unter Vordächern und in Gebäuden keine Kante.
- Im Test `_resp` liegen 3 bis 4 gefallene Figuren an falscher Stelle, seit langem, ohne sichtbare Folgen im Spiel.
- Bis zu 4 Spieler, keine Zwischenserver. Blockiert ein Router, klappt die direkte Verbindung nicht.
