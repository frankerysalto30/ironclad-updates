# Technik

Godot 4.8 stable, Forward+, alles in GDScript. Karten, Effekte, Waffenanimationen und Oberfläche entstehen im Code, es gibt fast keine Szenendateien. Der Godot-Editor ist nicht nötig.

## Einrichten (Linux)
```
curl -LO https://github.com/godotengine/godot/releases/download/4.8-stable/Godot_v4.8-stable_linux.x86_64.zip
```
Entpacken und als `godot` in den PATH legen. Zum Veröffentlichen außerdem `Godot_v4.8-stable_export_templates.tpz` von derselben Seite nach `~/.local/share/godot/export_templates/4.8.stable/` entpacken. Für Bilder ohne Bildschirm: `xvfb`, `imagemagick` und Vulkan in Software (`mesa-vulkan-drivers`). Danach `spiel/tools/einrichten.sh`, der erste Import dauert etwa 6 Minuten.

Unter Windows lässt sich `spiel/project.godot` direkt mit Godot 4.8 öffnen und mit F5 starten. Die Werkzeuge brauchen Bash (WSL oder Git Bash, dort ungetestet).

## Skripte in `spiel/scripts`
| Datei | Aufgabe |
|---|---|
| `boot.gd` | Startprogramm und Updates. Enthält `VERSION`. Darf keine anderen Spielskripte benutzen. |
| `main.gd` | Ladebild, alle Menüseiten, Einstellungen, Start eines Gefechts |
| `game.gd` | Gefecht: Teams, Punkte, Schaden, Abschussserien, Abgleich im Netz |
| `player.gd`, `soldier.gd`, `bot.gd` | Spieler, gemeinsame Basis, KI-Soldaten |
| `viewmodel.gd`, `ik.gd`, `upper_body.gd` | Waffe und Arme in Ego- und Außenansicht |
| `weapons.gd`, `grenade.gd`, `special.gd` | Waffendaten und Aufsätze (`ATT`, `eff()`), Granaten, Spezialausrüstung |
| `modes.gd` | Frei für alle, Abschuss bestätigt, Stützpunkt, Waffenspiel (Modi 4 bis 7) |
| `survival.gd`, `sv_events.gd` | Überleben (Modus 2): Wellen, Kaufstation, Ereignisse, Karten |
| `campaign.gd`, `missions.gd` | Kampagne (Modus 8): Ablauf, Texte und Ziele |
| `mutators.gd` | Spielvarianten, eigene Regeln, Tageseinsatz |
| `record.gd`, `orders.gd` | Statistiken, Medaillen, Erfolge, Prestige, Aufträge, Waffenränge |
| `net.gd`, `replay.gd` | Mehrspieler, Wiederholung des letzten Abschusses |
| `world.gd`, `map_town.gd`, `map_frost.gd`, `maps.gd` | Basis und Hafen, Altstadt, Frostlager, Kartenliste |
| `fx.gd`, `hud.gd`, `settings.gd`, `lib.gd` | Effekte, Anzeigen, Einstellungen und Tasten, gemeinsame Hilfen |

`preload_all` und `Lib.scene()` laden Modelle vor. Gespeichert wird über die Liste `KEYS` in `settings.gd`.

## Häufige Aufgaben
- **Neue Waffe:** Eintrag in `Weapons.LIST`, Modell nach `assets/guns`, Symbol mit dem Test `_icons`. Prüfen mit `vm.sh` und `_newg`.
- **Neue Karte:** Skript erweitert `world.gd` oder `map_town.gd` (`_layout`, `_lights`, `_points`, `views`). **Hinten** an `LIST` in `maps.gd` anhängen, der Index geht über das Netz.
- **Neue Spielvariante:** Eintrag in `mutators.gd`, Unverträgliches in `EXCL`.
- **Neue Einstellung:** Variable in `settings.gd`, Name in `KEYS`, Bedienung in `main.gd` unter `_p_set`.
- **Neue Taste:** `Settings.KEYS_DEF`, Anzeigetext immer über `Settings.key(aktion)`.
- **Schwierigkeit:** `SKILL`, `ALLY` und `bot_dmg`. Ein simulierter Spieler kam auf ein Verhältnis von 8,0 / 2,4 / 0,9 / 0,4 über die vier Stufen (`kd.sh`).

## Mehrspieler
Der Gastgeber entscheidet alles. Fremde Figuren sind `Bot` mit `puppet=true`, Schaden läuft über `Game.deal()`. Einfache Ereignisse gehen über `Net.tell()` und die Liste `TELL`. Alle brauchen dieselbe Version. Verbindung direkt über ENet mit UPnP und STUN, der Raumcode läuft verschlüsselt über ntfy.sh.

## Werkzeuge in `spiel/tools`
Alle laufen aus jedem Ordner. Bilder und Protokolle landen in `spiel/.ausgabe/` (nicht im Git).

| Aufruf | Zweck |
|---|---|
| `einrichten.sh` | Umgebung prüfen, Assets importieren |
| `pruefen.sh [test …]` | Pflichttests, ohne Angabe alle wichtigen |
| `chk.sh scripts/*.gd` | Skripte prüfen. Ersetzt nicht ableitbare `:=` durch `=` |
| `md.sh MODUS SEKUNDEN` | Automatisches Gefecht, Karte über `M=0` bis `2` |
| `bt.sh 1280x720 NAME mu= mode= shots=8 q=1` | Bild aus einem Gefecht |
| `look.sh 1280x720 map=0 v=0 q=2 f=20 tag=a` | Bild der Karte |
| `mn.sh 1280x720 main play set0` | Bilder der Menüseiten |
| `vm.sh NAME m4 kr74` | Waffen in Ego-Ansicht |
| `mp.sh ID 2 mode=2` | Zwei bis vier Spiele gleichzeitig. Vorher `python3 tools/fakenet.py &` und `export no_proxy=127.0.0.1,localhost` |
| `kd.sh MODUS SEKUNDEN` | Balance über alle Schwierigkeitsstufen |
| `basis.sh`, `veroeffentlichen.sh` | Siehe [VEROEFFENTLICHEN.md](VEROEFFENTLICHEN.md) |
| `ph.py tex\|prop\|hdr 1k NAME` | Freie Assets von Poly Haven laden |
| `kit.py`, `guns*.py`, `chars.py`, `chartex.py`, `snd.py` | So wurden Waffen, Figuren und Klänge gebaut (Blender als Python-Modul `bpy`). Die Rohdaten (2,4 GB) liegen nicht im Repo, die fertigen Assets schon. |

Modi: 0 Team-Deathmatch, 1 Herrschaft, 2 Überleben, 3 Duell, 4 Frei für alle, 5 Abschuss bestätigt, 6 Stützpunkt, 7 Waffenspiel, 8 Kampagne.

Einzelner Test: `godot --headless --fixed-fps 60 res://tests/_surv.tscn`. Neuer Test: `tests/name.gd` schreiben und `tests/_name.tscn` von einer vorhandenen Szene kopieren, darin den Skriptnamen ändern.

Ohne Grafikkarte sind Bilder langsam: bei hoher Qualität (`q=2`) mindestens `f=20` Bilder und `TO=170` Sekunden, höchstens zwei Renderer gleichzeitig.

## Grundpaket: die wichtigste Falle
Spieler haben die meisten Assets schon im Grundpaket der Version 2. Der Update-Export lässt diese Ordner und Dateien deshalb weg (`exclude_filter` der Vorlage „Start“ in `export_presets.cfg`), darunter **alles in `assets/snd`, `assets/chars` und `assets/font`**.
- Eine geänderte oder neue Datei dort läuft bei dir, **kommt aber nie beim Spieler an**.
- Neue Klänge und Modelle daher in einen neuen Ordner legen, zum Beispiel `assets/wetter/`. Geänderte unter neuem Namen speichern.
- `python3 tools/ausschluss.py` findet solche Fehler. `veroeffentlichen.sh` ruft es selbst auf.

## Weitere Fallen
- **Kein neues `class_name`:** Die Klassenliste stammt aus dem Grundpaket, neue Namen kennt das Spiel beim Spieler nicht. Neue Skripte mit `preload("res://scripts/…")` einbinden.
- Konstanten in Lambdas sind nicht immer sichtbar, dann als Konstante der Klasse anlegen. Mehrzeilige Lambdas nicht in Funktionsargumente schreiben.
- Das Wegenetz wird synchron gebaut (`bake_nav`). Danach zwei Physikbilder warten, sonst liegen Punkte bei 0,0,0.
- Reflexionssonden immer mit `AMBIENT_DISABLED`.
- `World.set_time()` setzt Nebel, Licht und Wetter zurück. Eigene Änderungen danach neu setzen.
- Unsichtbare Menüelemente fangen Mausbewegungen ab, `mouse_filter` auf Ignorieren stellen. Eingaben mit echten Ereignissen testen (`_mouse`, `_keys`).
- Trefferzonen sind Ragdoll-Knochen. Nach einem Wiedereinstieg prüfen, ob sie mitwandern (`_resp`).
- Die Karten haben unsichtbare Grenzwände, an denen Strahlen hängen bleiben.
- Menüseiten wachsen nach unten. Nach Änderungen am Mehrspielerraum `tools/pruefen.sh raum` laufen lassen, damit nichts aus dem Bild rutscht.

## Überleben und Oberfläche (29.12.)
- `Survival.state()` überträgt Wellenstärke, Abschussserie, Zeitfenster, Teamprämie, Sonderwelle und Bereitschaft im Feld 9 von `Game.sync_data()`. Nur der Gastgeber berechnet Prämien, Käufe und Rückkehr. Die Vorschau darf den Zufallsgenerator nicht verändern.
- `tools/pruefen.sh einsatz` prüft den Menüeinstieg, 60 Wellenpläne, Serienprämie und Ablauf. Mit Bildschirm erzeugt `godot --resolution 1280x720 res://tests/_einsatz.tscn -- pic=1` Bilder der Oberfläche ohne 3D-Hintergrund.
- `tools/mp.sh rettung 2 mode=2 squad=0 rettung=1` mit fakenet wie oben. Beide Protokolle müssen „Teammunition true“ und „OK Rettung“ mit Restgeld 800 zeigen.
