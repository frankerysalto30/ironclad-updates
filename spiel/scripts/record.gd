extends RefCounted
## Soldatenakte: Statistiken, Medaillen, Erfolge, Belohnungen und Prestige.

# Kennung: Name, Bedingung, Zeichen
const MEDALS := {
	"kopf": ["Kopfjäger", "Kopfschuss", "◎"], "x2": ["Doppelkill", "Zwei Abschüsse kurz hintereinander", "2"], "x3": ["Dreifachkill", "Drei Abschüsse kurz hintereinander", "3"], "x4": ["Vierfachkill", "Vier Abschüsse kurz hintereinander", "4"], "x5": ["Massaker", "Fünf oder mehr Abschüsse kurz hintereinander", "5"],
	"s5": ["Blutrausch", "5 Abschüsse ohne Tod", "V"], "s10": ["Unaufhaltsam", "10 Abschüsse ohne Tod", "X"], "s15": ["Legende", "15 Abschüsse ohne Tod", "XV"], "s20": ["Gott des Krieges", "20 Abschüsse ohne Tod", "XX"],
	"erst": ["Erster Abschuss", "Der erste Abschuss des Gefechts", "I"], "rache": ["Rache", "Den ausgeschaltet, der dich zuletzt erwischt hat", "R"], "ende": ["Spielverderber", "Eine Serie ab 4 beendet", "!"], "weit": ["Distanzschuss", "Über 45 Meter", "»"],
	"messer": ["Lautlos", "Abschuss mit dem Messer", "†"], "luft": ["Aus der Luft", "Im Sprung getroffen", "^"], "rutsch": ["Rutschpartie", "Beim Rutschen getroffen", "~"], "wand": ["Röntgenblick", "Durch eine Wand oder einen Gegner geschossen", "#"],
	"letzte": ["Letzte Kugel", "Mit der letzten Kugel im Magazin", "1"], "knapp": ["Am seidenen Faden", "Mit weniger als 20 Leben", "%"], "schutz": ["Schutzengel", "Einen Angreifer deiner Kameraden ausgeschaltet", "+"], "zurueck": ["Comeback", "Nach drei Toden in Folge", "<"], "bumm": ["Zwei auf einen Streich", "Zwei Gegner mit einer Explosion", "B"], "schnell": ["Schnellzieher", "Direkt nach dem Waffenwechsel", "S"]}
const RARE := {"kopf": 0, "x2": 0, "x3": 1, "x4": 2, "x5": 3, "s5": 1, "s10": 2, "s15": 3, "s20": 3, "erst": 0, "rache": 0, "ende": 1, "weit": 1, "messer": 1, "luft": 1, "rutsch": 1, "wand": 1, "letzte": 1, "knapp": 1, "schutz": 0, "zurueck": 1, "bumm": 2, "schnell": 1}
const COLS := [Color(0.80, 0.56, 0.36), Color(0.82, 0.86, 0.90), Color(1.0, 0.78, 0.30), Color(0.72, 0.52, 1.0)]

# Titel, Text, Statistik, Ziel, EP
const FEATS := [
	["Frischling", "Spiele dein erstes Gefecht zu Ende", "games", 1, 300], ["Veteran", "Spiele %d Gefechte", "games", 25, 2000], ["Dauerbrenner", "Spiele %d Gefechte", "games", 100, 6000],
	["Schütze", "Schalte %d Gegner aus", "kills", 100, 800], ["Jäger", "Schalte %d Gegner aus", "kills", 500, 2500], ["Schlächter", "Schalte %d Gegner aus", "kills", 2000, 8000], ["Kopfgeldjäger", "Erziele %d Kopfschüsse", "heads", 100, 2000], ["Scharfrichter", "Erziele %d Kopfschüsse", "heads", 500, 7000],
	["Schattenklinge", "Schalte %d Gegner mit dem Messer aus", "knife", 50, 3000], ["Sprengmeister", "Schalte %d Gegner mit Explosionen aus", "boom", 75, 3000], ["Adlerauge", "Triff einen Gegner aus %d Metern tödlich", "far", 60, 2000], ["Unsterblich", "Schaffe eine Serie von %d Abschüssen", "best", 15, 4000],
	["Sieger", "Gewinne %d Gefechte", "wins", 10, 1500], ["Feldherr", "Gewinne %d Gefechte", "wins", 50, 6000], ["Überlebender", "Erreiche Welle %d im Überlebensmodus", "wave", 10, 2500], ["Letzter Mann", "Erreiche Welle %d im Überlebensmodus", "wave", 20, 8000],
	["Eisenwolf", "Schließe die Kampagne ab", "camp", 7, 5000], ["Perfektionist", "Hole alle %d Sterne der Kampagne", "stars", 21, 10000], ["Archivar", "Finde alle %d Fundstücke", "intel", 21, 6000], ["Pflichtbewusst", "Schaffe %d Tageseinsätze", "daily", 5, 3000], ["Eisern", "Schaffe %d Tageseinsätze", "daily", 20, 9000],
	["Ordensträger", "Sammle %d Medaillen", "medals", 200, 2500], ["Lametta", "Sammle %d Medaillen", "medals", 1000, 7000], ["Waffennarr", "Bringe %d Waffen auf Gold", "gold", 5, 6000], ["Chaot", "Gewinne %d Gefechte mit Spielvarianten", "mutwin", 15, 4000], ["Wiedergeboren", "Steige einmal ins Prestige auf", "prestige", 1, 5000]]

# Name, Farbe, ab Stufe, ab Prestige
const TRACERS := [["Standard", Color(0, 0, 0, 0), 0, 0], ["Rot", Color(1.0, 0.12, 0.06), 4, 0], ["Grün", Color(0.15, 1.0, 0.25), 7, 0], ["Blau", Color(0.15, 0.5, 1.0), 10, 0], ["Violett", Color(0.7, 0.2, 1.0), 14, 0], ["Weiß", Color(0.9, 0.95, 1.0), 18, 0], ["Gold", Color(1.0, 0.72, 0.12), 0, 1], ["Regenbogen", Color(1, 1, 1, 0.5), 0, 2]]
const KILLFX := [["Keiner", "", 0, 0], ["Funkenregen", "kfunk", 5, 0], ["Konfetti", "konf", 9, 0], ["Asche", "kasche", 13, 0], ["Blitzschlag", "kblitz", 17, 0], ["Goldregen", "kgold", 0, 1], ["Seelenlicht", "kseele", 0, 2]]
const RANKS := ["Rekrut", "Schütze", "Gefreiter", "Obergefreiter", "Hauptgefreiter", "Unteroffizier", "Feldwebel", "Oberfeldwebel", "Leutnant", "Oberleutnant", "Hauptmann", "Major", "Oberst", "General"]
const TOP := 25           # ab dieser Stufe geht es ins Prestige

static func rank() -> String: return RANKS[mini((Settings.level() - 1) / 2, RANKS.size() - 1)]
static func open_(q: Array) -> bool: return Settings.prestige > q[3] or (Settings.prestige >= q[3] and Settings.level() >= q[2])
static func need(q: Array) -> String: return "" if open_(q) else ("Prestige %d" % q[3] if q[3] else "Stufe %d" % q[2])
static func tracer() -> Color:
	var q: Array = TRACERS[clampi(Settings.tracer, 0, TRACERS.size() - 1)]
	if not open_(q): return Color(0, 0, 0, 0)
	return Color.from_hsv(fmod(Soldier.clock * 0.7, 1.0), 0.85, 1.0) if q[1].a == 0.5 else q[1]
static func killfx() -> String:
	var q: Array = KILLFX[clampi(Settings.killfx, 0, KILLFX.size() - 1)]; return q[1] if open_(q) else ""
static func stat(k: String) -> int:
	match k:
		"kills": return Settings.total_kills
		"wins": return Settings.wins
		"wave": return Settings.best_wave
		"daily": return Settings.daily_n
		"prestige": return Settings.prestige
		"camp": return Settings.camp.values().filter(func(q): return q.done).size()
		"stars": return Settings.camp.values().reduce(func(a, q): return a + q.stars, 0)
		"intel": return Settings.camp.values().reduce(func(a, q): return a + (q.intel & 1) + (q.intel >> 1 & 1) + (q.intel >> 2 & 1), 0)
		"medals": return Settings.medals.values().reduce(func(a, n): return a + n, 0)
		"gold": return Settings.wkills.values().filter(func(n): return n >= 250).size()
	return int(Settings.stats.get(k, 0))
static func add(k: String, n := 1) -> void: Settings.stats[k] = int(Settings.stats.get(k, 0)) + n
static func top(k: String, n: int) -> void: Settings.stats[k] = maxi(int(Settings.stats.get(k, 0)), n)
static func text(q: Array) -> String: return q[1] % q[3] if q[1].contains("%d") else q[1]

## Neue Erfolge gutschreiben
static func check(g: Node) -> void:
	for i in FEATS.size():
		var q: Array = FEATS[i]
		if Settings.feats.has(i) or stat(q[2]) < q[3]: continue
		Settings.feats[i] = true; Settings.xp += q[4]
		if g: g.hud.toast("ERFOLG: " + q[0].to_upper(), text(q), "+%d EP" % q[4], COLS[2])
static func medal(g: Node, id: String) -> void:
	Settings.medals[id] = int(Settings.medals.get(id, 0)) + 1; Settings.xp += [25, 50, 100, 250][RARE[id]]; g.got[id] = int(g.got.get(id, 0)) + 1; g.hud.medal(id)

static func kill(g: Node, v: Soldier, wn: String, head: bool, dist: float, multi: int, first: bool, revenge: bool, vstreak: int) -> void:
	var p: Player = g.player; var now := p.now()
	if head: add("heads"); medal(g, "kopf")
	top("far", int(dist)); top("best", p.streak)
	if multi >= 2: medal(g, "x%d" % mini(multi, 5))
	if p.streak in [5, 10, 15, 20]: medal(g, "s%d" % p.streak)
	if first: medal(g, "erst")
	if revenge: medal(g, "rache")
	if vstreak >= 4: medal(g, "ende")
	if g.row_deaths >= 3: medal(g, "zurueck")
	g.row_deaths = 0
	var gun := false
	for w in Weapons.LIST.values(): if w.name == wn and not w.has("nade"): gun = true
	if wn.contains("esser"): add("knife"); medal(g, "messer")
	elif not gun:
		add("boom")
		if now - g.boom_t < 0.15: medal(g, "bumm"); g.boom_t = -9.0
		else: g.boom_t = now
	if gun:
		if dist > 45: medal(g, "weit")
		if not p.is_on_floor() and p.air_t > 0.12: medal(g, "luft")
		if p.sliding > 0.0: medal(g, "rutsch")
		if g.pierced: medal(g, "wand")
		if p.gun().mag <= 1 and p.wd().mag > 2: medal(g, "letzte")
		if now - p.swap_t < 1.3: medal(g, "schnell")
	if p.alive and p.hp < 20.0 and not g.mu.has("vampir"): medal(g, "knapp")
	if v is Bot and v.target is Bot and v.target.team == p.team and v.visible_now and now - v.last_shot < 1.5: medal(g, "schutz")
	var fx := killfx(); if fx: g.fx.flourish(fx, v.chest())
	check(g)
static func finish(g: Node, win: bool) -> void:
	add("games"); add("time", int(g.played)); add("shots", g.player.fired); add("hits", g.player.landed); add("deaths", g.player.deaths)
	if win and g.mu: add("mutwin")
	check(g)
static func prestige() -> void:
	if Settings.level() < TOP: return
	Settings.prestige += 1; Settings.xp = 0; check(null); Settings.save_cfg()

# ---------------------------------------------------------------- Zeichnen
static func badge(c: CanvasItem, p: Vector2, r: float, id: String, a := 1.0, have := true) -> void:
	var col: Color = COLS[RARE[id]] if have else Color(0.4, 0.43, 0.46); var o := PackedVector2Array(); var i_ := PackedVector2Array()
	for i in 6: var d := Vector2.from_angle(PI / 6 + i * PI / 3); o.append(p + d * r); i_.append(p + d * r * 0.80)
	c.draw_colored_polygon(o, Color(col, a)); c.draw_colored_polygon(i_, Color(0.05, 0.06, 0.075, a)); i_.append(i_[0]); c.draw_polyline(i_, Color(col.lightened(0.35), 0.5 * a), 1.2, true)
	var t: String = MEDALS[id][2]; var s := int(r * (0.98 if t.length() < 2 else 0.74)); var w := HUD.FB.get_string_size(t, 0, -1, s).x; c.draw_string(HUD.FB, p + Vector2(-w * 0.5, s * 0.36), t, 0, -1, s, Color(col.lightened(0.25), a))
static func star(c: CanvasItem, p: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10: pts.append(p + Vector2.from_angle(-PI / 2 + i * PI / 5) * (r if i % 2 == 0 else r * 0.42))
	c.draw_colored_polygon(pts, col)
