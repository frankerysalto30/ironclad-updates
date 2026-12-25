extends Node
## Spielvarianten: verändern die Regeln eines Gefechts und lassen sich mischen. Auch Tageseinsatz und eigene Gefechte.

# Kennung, Name, Erklärung
const LIST := [
	["kopf", "Dickschädel", "Alle Gegner haben riesige Köpfe."],
	["nurkopf", "Nur Kopfschüsse", "Kugeln in Körper und Beine richten nichts aus."],
	["glas", "Glaskanone", "Jeder Treffer ist tödlich, auch für dich."],
	["mond", "Mondsprung", "Halbe Schwerkraft, weite Sprünge."],
	["knall", "Explosivmunition", "Deine Kugeln explodieren beim Einschlag."],
	["leiche", "Kettenreaktion", "Gefallene explodieren und reißen ihre Kameraden mit."],
	["zeit", "Zeitlupe", "Jeder Abschuss bremst kurz die Zeit."],
	["turbo", "Turbo", "Alle laufen anderthalbmal so schnell."],
	["inf", "Endlosmagazin", "Nie wieder nachladen, dazu Granaten im Überfluss."],
	["zufall", "Wundertüte", "Nach jedem Abschuss bekommst du eine zufällige Waffe."],
	["vampir", "Vampir", "Du verlierst ständig Leben. Nur Abschüsse heilen."],
	["geist", "Geisterjagd", "Gegner sind fast unsichtbar, bis sie schießen oder getroffen werden."],
	["feuer", "Sperrfeuer", "Alle paar Sekunden schlägt irgendwo Artillerie ein."],
	["nebel", "Dichter Nebel", "Du siehst kaum 20 Meter weit."],
	["sturm", "Unwetter", "Gewitter am Hafen, Sandsturm in der Stadt, Schneesturm im Frostlager."],
	["pistole", "Cowboys", "Nur Pistolen, für alle."],
	["scharf", "Scharfschützen", "Nur Scharfschützengewehre, für alle."],
	["messer", "Messerkampf", "Dein Messer tötet sofort und gibt kurz Tempo. Du hast nur ein Magazin."]]
const EXCL := [["pistole", "scharf", "zufall", "messer"], ["zufall", "inf"], ["kopf", "geist"], ["nurkopf", "knall"], ["nurkopf", "messer"], ["messer", "inf"], ["sturm", "nebel"]]

static func info(id: String) -> Array:
	for q in LIST: if q[0] == id: return q
	return []
## Schaltet eine Variante um und wirft aus, was sich damit beißt.
static func toggle(a: Array, id: String) -> void:
	if a.has(id): a.erase(id); return
	a.append(id)
	for e in EXCL: if e.has(id): for o in e: if o != id: a.erase(o)
static func names(a: Array) -> String: return ", ".join(PackedStringArray(a.map(func(k): return info(k)[1] if info(k) else "")))
static func roll(r: RandomNumberGenerator, n: int, skip := []) -> Array:
	var a := []; var guard := 0
	while a.size() < n and guard < 60: guard += 1; var id: String = LIST[r.randi() % LIST.size()][0]; if not a.has(id) and not skip.has(id): toggle(a, id)
	return a

# ---------------------------------------------------------------- Tageseinsatz
const OPS_A := ["Eiserner", "Stiller", "Blinder", "Roter", "Schwarzer", "Letzter", "Goldener", "Kalter", "Wilder", "Tiefer"]
const OPS_B := ["Donner", "Wolf", "Morgen", "Hammer", "Schwur", "Sturm", "Falke", "Winter", "Zorn", "Nebel"]
static func today() -> String: return Time.get_date_string_from_system()
static func daily(day := today()) -> Dictionary:
	var r := RandomNumberGenerator.new(); r.seed = day.hash()
	for i in 3: r.randi()
	var m: int = [0, 1, 4, 5, 6, 0][r.randi() % 6]
	return {name = OPS_A[r.randi() % OPS_A.size()] + " " + OPS_B[r.randi() % OPS_B.size()], mode = m, map = r.randi() % 3, night = r.randi() % 2 == 1, mu = roll(r, 2, ["nebel"] if m == 4 else []), rules = {lim = 0}, daily = day}
static func daily_done() -> bool: return Settings.daily_last == today()
static func daily_win(g: Game) -> void:
	if daily_done(): return
	var y := Time.get_date_string_from_unix_time(int(Time.get_unix_time_from_datetime_string(today())) - 86400)
	Settings.daily_run = Settings.daily_run + 1 if Settings.daily_last == y else 1; Settings.daily_last = today(); Settings.daily_n += 1
	var ep := 2000 + 500 * mini(Settings.daily_run - 1, 6); Settings.xp += ep; g.hud.toast("TAGESEINSATZ GESCHAFFT", "Serie: %d %s" % [Settings.daily_run, "Tag" if Settings.daily_run == 1 else "Tage"], "+%d EP" % ep, HUD.GOLD)

# ---------------------------------------------------------------- Laufendes Gefecht
var g: Game
var on := {}
var t := 0.0
var fire_t := 6.0
var knall_t := 0.0
var slow_end := 0
var rush := 0.0
var fogk := 0.0
var storm: Node3D

func setup(game: Game, ids: Array) -> void:
	g = game
	for k in ids: if info(k): on[k] = true
	_fog()
	if on.has("sturm"): storm = preload("res://scripts/weather.gd").new(); add_child(storm); storm.setup(g.world, g.map_i)
	if on.has("mond"): PhysicsServer3D.area_set_param(g.get_world_3d().space, PhysicsServer3D.AREA_PARAM_GRAVITY, 3.2)
func _fog() -> void: if on.has("nebel"): var e := g.world.env; e.fog_density = 0.075; e.volumetric_fog_density = 0.03; e.fog_sky_affect = 0.9
func _exit_tree() -> void:
	if storm: storm.stop()
	if on.has("nebel"): g.world.env.fog_sky_affect = 0.0; g.world.set_time(g.world.is_night)
	if on.has("mond"): PhysicsServer3D.area_set_param(g.world.get_world_3d().space, PhysicsServer3D.AREA_PARAM_GRAVITY, 9.8)
	if slow_end: Engine.time_scale = 1.0

## Schaden vor der Abrechnung anpassen
func damage(dm: float, s: Soldier, from: Soldier, part: String, wn: String) -> float:
	if from == null or s == from: return dm
	if on.has("messer") and wn == "Kampfmesser": return 999.0
	if on.has("nurkopf") and from.human and part != "head" and wn != "Kampfmesser" and Weapons.LIST.values().any(func(w): return w.name == wn and not w.has("nade")): return 0.0
	if on.has("glas") and wn != "Artillerie": return dm if dm < 6.0 else 999.0
	return dm
func gun_for(id: String, second := false) -> String:
	if on.has("pistole") and not Weapons.LIST[id].has("pistol"): return Settings.secondary if not second else ["p9", "r357", "gr18", "c40"].pick_random()
	if on.has("scharf") and Weapons.LIST[id].cls != "Scharfschützengewehr": return ["sr7", "svk", "am50", "kord"].pick_random()
	return id
func bullet(from: Soldier, at: Vector3) -> void:
	if not on.has("knall") or from != g.player or t - knall_t < 0.1: return
	knall_t = t; g.explode(at, 2.6, 46.0, null if at.distance_to(from.chest()) < 2.6 else from, "Explosivmunition", 0.35)
func died(v: Soldier, k: Soldier) -> void:
	if on.has("leiche") and g.master:
		var p := v.global_position + Vector3.UP * 0.6; var kid := k.get_instance_id() if k else 0
		g.get_tree().create_timer(0.22, false).timeout.connect(func(): if is_instance_valid(g) and not g.over: g.explode(p, 4.6, 125.0, instance_from_id(kid) as Soldier if kid and is_instance_id_valid(kid) else null, "Kettenreaktion", 0.8))
	if k != g.player or v == k: return
	if on.has("zeit") and g.net == null and not g.over: slow_end = Time.get_ticks_msec() + 420; Engine.time_scale = 0.28
	if on.has("vampir"): k.hp = minf(k.max_hp, k.hp + 45.0)
	if on.has("messer"): rush = 3.0
	if on.has("zufall") and g.sv == null and g.mode != Game.Modes.GG and k.alive:
		var c := Weapons.LIST.keys().filter(func(q): return q != g.player.gun().id); g.player.give(c.pick_random())
func speed(s: Soldier) -> float: return (1.45 if on.has("turbo") else 1.0) * (1.3 if rush > 0.0 and s == g.player else 1.0)

func _process(dt: float) -> void:
	_fog()
	if slow_end and Time.get_ticks_msec() > slow_end: slow_end = 0; if not g.rp.on: Engine.time_scale = 1.0
	if g.paused or g.frozen or g.over: return
	t += dt; rush -= dt; var p := g.player
	if on.has("vampir") and p.alive: p.hp = maxf(1.0, p.hp - dt * 4.0)
	if on.has("inf") and p.alive and fmod(t, 5.0) < dt: p.frags = maxi(p.frags, 2); p.smokes = maxi(p.smokes, 1)
	if on.has("geist"):
		for b in g.bots:
			if b.team != p.team and b.alive: b.ghost(lerpf(b.ghost_a, 0.0 if b.now() - b.last_shot < 0.8 or b.now() - b.last_hurt < 1.2 or b.global_position.distance_to(p.global_position) < 4.5 else 0.94, 1.0 - exp(-dt * 7.0)))
			elif b.ghost_a > 0.0: b.ghost(0.0)
	if on.has("feuer") and g.master:
		fire_t -= dt
		if fire_t <= 0.0:
			fire_t = randf_range(4.0, 8.0); var c: Vector3 = p.global_position if randf() < 0.45 else Vector3(randf_range(-30, 30), 0, randf_range(-36, 36)); var n := randi_range(2, 4)
			for i in n:
				var q := g.nav_point(c + Vector3(randf_range(-9, 9), 0, randf_range(-9, 9))); if g.ray(q + Vector3.UP * 0.5, q + Vector3.UP * 20.0, 1): continue
				Lib.play3d(g, "whiz_%d" % (randi() % 4), q, 8, 60); g.fx.impact("concrete", q, Vector3.UP)
				g.get_tree().create_timer(1.1 + i * 0.35, false).timeout.connect(func(): if is_instance_valid(g) and not g.over: g.explode(q, 5.0, 95.0, null, "Artillerie", 1.1))
