extends Node3D
## Überleben: Beutestücke, Versorgungskisten, Aufträge, Sonderwellen und Verbesserungskarten.
## Der Gastgeber entscheidet, go() läuft auf allen PCs.

const LOOT := {"tod": ["SOFORTTOD", "Jeder Treffer tötet, 15 Sekunden", "†", Color(1.0, 0.3, 0.2)], "geld": ["DOPPELTES GELD", "20 Sekunden lang", "$", Color(0.5, 1.0, 0.6)], "muni": ["VOLLE MUNITION", "Für alle", "≡", Color(0.4, 0.75, 1.0)], "bombe": ["VERNICHTUNG", "Alle Gegner auf dem Feld fallen", "!", Color(1.0, 0.75, 0.2)]}
const WAVES := {"nebel": "Angriff im Nebel", "sturm": "Das Wetter schlägt um", "turbo": "Raserei, sie rennen", "geist": "Getarnte Truppen", "leiche": "Kettenreaktion, haltet Abstand", "feuer": "Artilleriebeschuss, bleibt in Bewegung"}
# Kennung, Name, Wirkung, Höchststand
const CARDS := [["dmg", "Harte Kerne", "12 % mehr Schaden", 6], ["hp", "Dickes Fell", "20 Leben mehr", 5], ["fast", "Geölte Finger", "12 % schneller nachladen", 4], ["speed", "Leichte Stiefel", "6 % schneller laufen", 4], ["spez", "Zweitbatterie", "Spezialausrüstung lädt 30 % schneller", 4],
	["frei", "Glückspatrone", "Jeder achte Schuss kostet keine Munition", 4], ["reg", "Zähes Blut", "Heilung setzt eine Sekunde früher ein", 3], ["head", "Falkenauge", "25 % mehr Schaden bei Kopfschüssen", 4], ["raub", "Blutsauger", "Jeder Abschuss heilt 7 Leben", 4], ["frag", "Bombengürtel", "Jede Welle eine Granate mehr", 3]]

var sv: Node
var g: Game
var deck := {}            # gewählte Karten -> Stufe
var offer := []           # drei Karten zur Auswahl
var insta := 0.0
var money2 := 0.0
var things := {}          # Nummer -> {n, k, t}
var nr := 0
var job := {}             # laufender Auftrag
var job_node: Node3D
var special := ""
var crate_t := -1.0
var ask := 0.0

func setup(s: Node) -> void: sv = s; g = s.g
func lvl(k: String) -> int: return int(deck.get(k, 0))
func tell(what: String, id := 0, at := Vector3.ZERO, s := "") -> void:
	go(what, id, at, s)
	if g.net: g.net.tell("sve", [what, id, at, s])
func pay(n: int) -> void: for h in g.humans(): h.money += n

# ---------------------------------------------------------------- Gastgeber
func wave_start(n: int) -> void:
	if not g.master: return
	if n >= 8 and n % 5 == 3: tell("welle", 0, Vector3.ZERO, WAVES.keys().pick_random())
	crate_t = randf_range(12.0, 25.0) if n >= 2 and n % 2 == 0 else -1.0
	if n >= 3 and n % 3 == 0: _job(n)
func _job(n: int) -> void:
	var k: String = ["zone", "kopf", "eile"].pick_random()
	if k == "zone":
		var z: Array = g.world.zones.filter(func(q): return q.y < 1.0); tell("auftrag", 100, z.pick_random(), "zone")
	elif k == "eile": tell("auftrag", 35 + g.wave_left * 4, Vector3.ZERO, "eile")
	else: get_tree().create_timer(9.0, false).timeout.connect(func():
		if g.over: return
		var L := g.bots.filter(func(b): return b.team == 1 and b.alive and not b.kind in [3, 6]); if L.is_empty(): return
		var b: Bot = L.pick_random(); b.max_hp *= 2.5; b.hp = b.max_hp; tell("auftrag", b.nid, Vector3(60, 0, 0), "kopf"))
func cleared(n: int) -> void:
	if special: tell("welle", 0, Vector3.ZERO, "")
	if job and job.k == "eile": tell("fertig", 1)
	if n % 3 == 0: tell("karten")
func drop(v: Soldier) -> void:
	if randf() > (0.055 if g.wave > 2 else 0.03) or things.size() >= 3: return
	nr += 1; tell("beute", nr, g.nav_point(v.global_position), LOOT.keys().pick_random())
func died(v: Soldier, k: Soldier) -> void:
	drop(v)
	if job and job.k == "kopf" and v.nid == job.nid: tell("fertig", 1 if k and k.team == 0 else 0)

# ---------------------------------------------------------------- Auf allen PCs
func go(what: String, id := 0, at := Vector3.ZERO, s := "") -> void:
	match what:
		"beute": if LOOT.has(s): things[id] = {n = _loot(at, s), k = s, t = 28.0}
		"kiste": things[id] = {n = _crate(at), k = "kiste", t = 60.0, y = at.y}; g.hud.banner("VERSORGUNGSKISTE", "Folge dem Rauch, sie bleibt nur eine Minute", 2.6); Lib.play2d(g, "jet", -14, 0.7)
		"weg": if things.has(id): things[id].n.queue_free(); things.erase(id)
		"nimm":
			if not things.has(id): return
			var k: String = things[id].k; things[id].n.queue_free(); things.erase(id); if k != "kiste": _boon(k)
		"welle":
			if special == "sturm" and g.mt.storm: g.mt.storm.stop(); g.mt.storm = null
			if special: g.mu.erase(special); if special == "nebel": g.world.env.fog_sky_affect = 0.0; g.world.set_time(g.world.is_night)
			if special == "geist": for b in g.bots: b.ghost(0.0)
			special = s if WAVES.has(s) and not g.mu.has(s) else ""
			if special: g.mu[special] = true
			if special == "sturm": g.mt.storm = preload("res://scripts/weather.gd").new(); g.mt.add_child(g.mt.storm); g.mt.storm.setup(g.world, g.map_i)
		"auftrag":
			job = {k = s, t = float(id if s != "kopf" else at.x), at = at, nid = id, p = 0.0, win = 1000 + 150 * g.wave}; if s == "zone": job.t = 100.0
			if s == "zone": job_node = g._flag_node(at, 5.0); g.flag_color({node = job_node}, HUD.GOLD)
			g.hud.toast("NEUER AUFTRAG", {"zone": "Haltet die markierte Zone 20 Sekunden", "kopf": "Schaltet das markierte Ziel aus", "eile": "Schließt die Welle in %d Sekunden ab" % id}[s], "+%d $" % job.win, HUD.GOLD)
		"fertig":
			if job.is_empty(): return
			if id: g.hud.toast("AUFTRAG ERFÜLLT", "Prämie für das ganze Team", "+%d $" % job.win, HUD.GOLD); Settings.xp += 250; if g.master: pay(job.win)
			else: g.hud.note("AUFTRAG GESCHEITERT")
			job = {}; if job_node: job_node.queue_free(); job_node = null
		"karten":
			var L := CARDS.filter(func(q): return lvl(q[0]) < q[3]); L.shuffle(); offer = L.slice(0, 3)
			if g.player.frags < 6: g.player.frags += lvl("frag")
			ask = 0.0
func pick(k: String) -> void:
	if not offer.any(func(q): return q[0] == k): return
	offer = []; deck[k] = lvl(k) + 1; var p := g.player
	if k == "hp" and p.alive and p.jug <= 0.0: p.max_hp = p.base_hp(); p.hp = p.max_hp
	Lib.play2d(g, "streak", -6, 1.3)
func _boon(k: String) -> void:
	var q: Array = LOOT[k]; g.hud.banner(q[0], q[1], 2.2); Lib.play2d(g, "streak", -3, 1.1)
	match k:
		"tod": insta = 15.0
		"geld": money2 = 20.0
		"muni": for w in g.player.guns: var e := Weapons.eff(w.id, w.att); w.mag = e.mag; w.res = maxi(w.res, e.res)
		"bombe":
			g.player.add_shake(0.8); g.fx.emit("bping", g.player.global_position + Vector3.UP * 6.0, Vector3.UP, 2.0); Lib.play2d(g, "explosion_far", 0, 0.8)
			if g.master:
				for b in g.bots.duplicate(): if b.team == 1 and b.alive: b.spawn_t = -9.0; if b.kind != 6: b.hurt(9999, null, "chest", Vector3.UP, "Vernichtung", b.chest())
				pay(400)
func crate_gift(h: Soldier) -> void:
	var L := ["ks0", "ks1", "ks3", "armor", "frag", "up", "cash", "cash"]; var k: String = L.pick_random()
	if k == "cash": h.money += 1000 + 100 * g.wave
	if h == g.player: gift(k)
	elif g.net: g.net.sv_gift.rpc_id(h.peer, k)
func gift(k: String) -> void:
	if k == "up" and g.player.gun().get("lvl", 0) >= sv.MAX_LVL: k = "armor"
	if k != "cash": sv.got(k)
	g.hud.toast("VERSORGUNGSKISTE", {"ks0": "Drohne", "ks1": "Luftschlag", "ks3": "Geschützturm", "armor": "Schutzweste", "frag": "Vier Splittergranaten", "up": "Deine Waffe ist eine Stufe besser", "cash": "Geld"}[k], "", Color(0.5, 1.0, 0.65))

func _loot(at: Vector3, k: String) -> Node3D:
	var n := Node3D.new(); add_child(n); n.global_position = at + Vector3.UP * 0.9; var col: Color = LOOT[k][3]
	var m := MeshInstance3D.new(); var b := SphereMesh.new(); b.radius = 0.17; b.height = 0.34; m.mesh = b; var mt := StandardMaterial3D.new(); mt.albedo_color = Color(col, 0.35); mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mt.roughness = 0.08; mt.metallic = 0.3; mt.rim_enabled = true; mt.emission_enabled = true; mt.emission = col; mt.emission_energy_multiplier = 0.6; m.material_override = mt; n.add_child(m)
	var l := Label3D.new(); l.text = LOOT[k][2]; l.font = HUD.FB; l.font_size = 96; l.pixel_size = 0.0024; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.modulate = Color(1, 1, 1); l.outline_modulate = Color(col, 0.8); l.outline_size = 14; l.no_depth_test = false; n.add_child(l)
	var o := OmniLight3D.new(); o.light_color = col; o.light_energy = 1.6; o.omni_range = 4.0; n.add_child(o); return n
func _crate(at: Vector3) -> Node3D:
	var n := Node3D.new(); add_child(n); n.global_position = at + Vector3.UP * 26.0
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q in [[Vector3(0, 0.42, 0), Vector3(1.1, 0.74, 0.76)], [Vector3(0, 0.05, 0), Vector3(1.2, 0.1, 0.86)], [Vector3(0, 0.82, 0), Vector3(1.16, 0.08, 0.82)], [Vector3(-0.36, 0.44, 0), Vector3(0.09, 0.80, 0.82)], [Vector3(0.36, 0.44, 0), Vector3(0.09, 0.80, 0.82)]]: g.world.box_mesh(st, Transform3D(Basis(), q[0]), q[1], 0.03)
	var m := MeshInstance3D.new(); m.mesh = st.commit(); m.material_override = sv._dark(); n.add_child(m)
	var c := MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = 1.9; s.height = 1.9; s.is_hemisphere = true; c.mesh = s; c.position.y = 3.6; c.name = "Schirm"; var mt := StandardMaterial3D.new(); mt.albedo_color = Color(0.36, 0.37, 0.27); mt.roughness = 0.95; mt.cull_mode = BaseMaterial3D.CULL_DISABLED; c.material_override = mt; n.add_child(c)
	var o := OmniLight3D.new(); o.light_color = Color(0.4, 1.0, 0.5); o.light_energy = 2.0; o.omni_range = 6.0; o.position.y = 1.2; n.add_child(o); return n

func _process(dt: float) -> void:
	if g == null or g.paused or g.over: return
	insta -= dt; money2 -= dt; ask -= dt
	if offer and ask <= 0.0 and g.player.alive and g.wave_t > 0.0: ask = 2.5; g.cards.emit()
	for id in things.keys():
		var q: Dictionary = things[id]; q.t -= dt; var n: Node3D = q.n
		if q.k == "kiste":
			var y: float = move_toward(n.global_position.y, q.y, dt * 5.0)
			if y <= q.y and n.global_position.y > q.y: g.fx.emit("ring", n.global_position, Vector3.UP, 0.5); Lib.play3d(g, "nade_bounce", n.global_position, 6, 40, 0.5); g.fx.smoke(Vector3(n.global_position.x, q.y, n.global_position.z) + Vector3(1.6, 0, 0)); n.get_node("Schirm").visible = false
			n.global_position.y = y
		else: n.rotation.y += dt * 2.0; n.position.y += sin(q.t * 3.0) * dt * 0.12; n.visible = q.t > 6.0 or fmod(q.t, 0.4) > 0.16
		if not g.master: continue
		if q.t <= 0.0: tell("weg", id); continue
		for h in g.humans():
			if h.alive and h.global_position.distance_to(Vector3(n.global_position.x, h.global_position.y, n.global_position.z)) < (1.4 if q.k != "kiste" else 1.9) and absf(n.global_position.y - h.global_position.y) < 2.2:
				tell("nimm", id); if q.k == "kiste": crate_gift(h)
				break
	if crate_t > 0.0 and g.master:
		crate_t -= dt
		if crate_t <= 0.0:
			for i in 20:
				var a := g.nav_point(Vector3(randf_range(-30, 30), 0.1, randf_range(-38, 38))); if a.y < 0.6 and g.ray(a + Vector3.UP * 0.6, a + Vector3.UP * 24.0, 1).is_empty(): nr += 1; tell("kiste", nr, a); break
	if job:
		job.t -= dt
		if job.k == "zone":
			var inn := g.humans().any(func(h): return h.alive and Vector2(h.global_position.x - job.at.x, h.global_position.z - job.at.z).length() < 5.0 and absf(h.global_position.y - job.at.y) < 2.5); if inn: job.p = minf(1.0, job.p + dt / 20.0)
			if job.p >= 1.0 and g.master: tell("fertig", 1); return
		if job and job.t <= 0.0 and g.master: tell("fertig", 0)

func draw(h: HUD, S: Vector2) -> void:
	var c := h.c; var p := g.player; var y := 372.0
	for q in [["SOFORTTOD", insta, Color(1.0, 0.4, 0.3)], ["DOPPELTES GELD", money2, Color(0.55, 1.0, 0.65)]]:
		if q[1] > 0.0: h.skew(Rect2(40, y, 286, 32), Color(0.02, 0.03, 0.04, 0.55), 5); h.T(HUD.FB, "%s   %d" % [q[0], ceili(q[1])], Vector2(56, y + 25), 24, q[2]); y += 38
	if special: h.T(HUD.FB, WAVES[special].to_upper(), Vector2(56, y + 24), 22, HUD.RED); y += 34
	if job:
		var tx: String = {"zone": "Zone halten  %d %%" % int(job.p * 100), "kopf": "Markiertes Ziel ausschalten", "eile": "Welle schnell abschließen"}[job.k]; h.skew(Rect2(40, y, 330, 62), Color(0.02, 0.03, 0.04, 0.6), 5); c.draw_rect(Rect2(40, y, 4, 62), HUD.GOLD)
		h.T(HUD.FM, "AUFTRAG  +%d $" % job.win, Vector2(58, y + 23), 19, HUD.GOLD); h.T(HUD.FS, tx, Vector2(58, y + 50), 24); h.T(HUD.FB, "%d" % ceili(job.t), Vector2(356, y + 42), 32, HUD.RED if job.t < 12 else HUD.WHITE, 2)
		var at := Vector3.INF
		if job.k == "zone": at = job.at + Vector3.UP * 3.0
		elif job.k == "kopf" and g.by_id.has(job.nid) and g.by_id[job.nid].alive: at = g.by_id[job.nid].global_position + Vector3.UP * 2.3
		if at != Vector3.INF: _mark(h, p, S, at, "◆" if job.k == "zone" else "†", HUD.GOLD)
	for q in things.values(): _mark(h, p, S, q.n.global_position + Vector3.UP * (1.4 if q.k == "kiste" else 0.5), "+" if q.k == "kiste" else LOOT[q.k][2], Color(0.5, 1.0, 0.65) if q.k == "kiste" else LOOT[q.k][3])
func _mark(h: HUD, p: Player, S: Vector2, at: Vector3, s: String, col: Color) -> void:
	var q := h._proj(p, at, S); if q == Vector2.INF: return
	q = q.clamp(Vector2(70, 90), S - Vector2(70, 220)); var d := at.distance_to(p.global_position); if d < 3.0: return
	h.c.draw_circle(q, 18, Color(0.02, 0.03, 0.04, 0.65)); h.c.draw_arc(q, 18, 0, TAU, 28, col, 2.4, true); h.T(HUD.FB, s, q + Vector2(0, 9), 25, col, 1); h.T(HUD.FM, "%d m" % int(d), q + Vector2(0, 39), 18, HUD.DIM, 1)
