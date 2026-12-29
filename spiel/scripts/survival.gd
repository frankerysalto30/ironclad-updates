extends Node3D
## Überleben: Gegnerarten und Wellen, Geld, Kaufstationen, Verbündete, Geschützturm und Hubschrauber.
## Der Gastgeber rechnet Wellen, Geld und Einheiten. Gekauftes wendet jeder PC auf seinen eigenen Spieler an.

signal changed
enum { REKRUT, STURM, BRECHER, SPRENGER, SCHARF, PANZER, JUGG, TRUPP, ELITE, PHANTOM, SANI }
const KINDS := [
	{n = "Rekrut", hp = 70, spd = 1.0, pay = 100, suit = 0, w = ["pp19", "sk5", "gr18"]},
	{n = "Sturmsoldat", hp = 105, spd = 1.05, pay = 130, suit = 1, w = ["kr74", "kr47", "m4", "vx10"]},
	{n = "Brecher", hp = 130, spd = 1.15, pay = 150, suit = 5, w = ["m870", "sg12", "as12"]},
	{n = "Sprengstoffträger", hp = 80, spd = 1.25, pay = 160, suit = 6, w = ["gr18"]},
	{n = "Scharfschütze", hp = 85, spd = 0.95, pay = 200, suit = 4, w = ["svk"]},
	{n = "Panzersoldat", hp = 300, spd = 0.85, pay = 300, suit = 7, w = ["br17", "kr47"]},
	{n = "Juggernaut", hp = 1500, spd = 0.62, pay = 1000, suit = 1, w = ["as12", "kr74"]},
	{n = "Sturmtrupp", hp = 170, spd = 1.05, pay = 0, suit = 0, w = ["m4", "mp9", "br17"]},
	{n = "Panzertrupp", hp = 420, spd = 0.95, pay = 0, suit = 1, w = ["br17", "as12", "m4"]},
	{n = "Phantom", hp = 90, spd = 1.15, pay = 220, suit = 1, w = ["sd9", "vx10"]},
	{n = "Sanitäter", hp = 120, spd = 1.0, pay = 220, suit = 3, w = ["mp9", "pp19"]}]
const TABS := ["WAFFEN", "AUSRÜSTUNG", "UNTERSTÜTZUNG"]
## Schlüssel, Name, Beschreibung, Preis
const GEAR := [
	["frag", "Granaten", "Füllt auf vier Splittergranaten auf", 400],
	["smoke", "Rauchgranaten", "Füllt auf drei Rauchgranaten auf", 200],
	["armor", "Schutzweste", "Fängt 100 Schaden ab", 1000],
	["revive", "Zweite Chance", "Du stehst nach dem nächsten Tod sofort wieder auf", 3500],
	["hp", "Zähigkeit", "150 statt 100 Leben, bis zum Ende", 2500],
	["fast", "Flinke Hände", "Ein Drittel schneller nachladen, bis zum Ende", 1500],
	["speed", "Leichtfuß", "12 % schneller laufen, bis zum Ende", 1500]]
const TEAM_AMMO := 500
const HELP := [
	["team_ammo", "Teammunition", "Füllt beide Waffen aller lebenden Spieler auf", TEAM_AMMO],
	["ks0", "Drohne", "Zeigt 30 Sekunden lang alle Gegner, Taste 3", 500],
	["ks1", "Luftschlag", "Bombenteppich auf dein Ziel, Taste 4", 2000],
	["ks2", "Juggernaut", "30 Sekunden schwere Panzerung, Taste 5", 3500],
	["ks3", "Geschützturm", "Schießt 90 Sekunden lang selbstständig, Taste 6", 2500],
	["ks4", "Kampfhubschrauber", "Kreist 45 Sekunden über dem Terminal, Taste 7", 5000],
	["squad", "Sturmtrupp", "Drei Soldaten kämpfen an deiner Seite", 2500],
	["elite", "Panzertrupp", "Drei schwer gepanzerte Soldaten", 5000]]
const UPGRADE := 1500
const AMMO := 300
const MAX_LVL := 4

const CHAIN_TIME := 5.0
const RESCUE := 1800
var chain := 0
var chain_time := 0.0
var wave_total := 0
var dividend := 0
var next_event := ""

const Events := preload("res://scripts/sv_events.gd")
var ev: Events
var heal_t := 0.0
var g: Game
var stations: Array[Vector3] = []
var perks := {}
var ready_ := {}          # Menschen, die nicht länger warten wollen (nid)
var ready_n := 0
var pause_len := 30.0
var queue: Array = []     # Gegnerarten, die in dieser Welle noch kommen
var units: Array = []
var uid := 0
var sp_t := 0.0
var beep_t := 0.0
var last_money := 0
var closed := 0           # Bild, in dem die Kaufstation zuging: dieselbe Taste soll sie nicht wieder öffnen

func setup(game: Game) -> void:
	g = game; ev = Events.new(); add_child(ev); ev.setup(self); stations.assign(game.world.stations)
	g.wave_t = 12.0
	for i in stations.size(): _station(stations[i], i * 1.1)
	for s in g.soldiers: if s.human: s.money = 500
	last_money = 500

func _station(p: Vector3, ry: float) -> void:
	var n := Node3D.new(); add_child(n); n.position = p; n.rotation.y = ry
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in [[Vector3(0, 0.42, 0), Vector3(1.5, 0.78, 0.78)], [Vector3(0, 0.05, 0), Vector3(1.62, 0.1, 0.9)], [Vector3(0, 0.84, 0), Vector3(1.58, 0.07, 0.86)], [Vector3(-0.62, 1.45, -0.28), Vector3(0.07, 1.2, 0.07)], [Vector3(0.62, 1.45, -0.28), Vector3(0.07, 1.2, 0.07)], [Vector3(0, 1.72, -0.28), Vector3(1.3, 0.66, 0.08)], [Vector3(-0.42, 0.95, 0.1), Vector3(0.45, 0.18, 0.32)]]: g.world.box_mesh(st, Transform3D(Basis(), b[0]), b[1], 0.025)
	var m := MeshInstance3D.new(); m.mesh = st.commit(); m.material_override = g.world.mats["steel"]; n.add_child(m)
	var scr := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(1.18, 0.54); scr.mesh = q; scr.position = Vector3(0, 1.72, -0.235); scr.material_override = g.world.glow(Color(0.10, 0.36, 0.22), 0.9); n.add_child(scr)
	for t in [["KAUFSTATION", 0.09, 64], ["WAFFEN  AUSRÜSTUNG  TRUPPEN", -0.1, 30]]:
		var l := Label3D.new(); l.text = t[0]; l.font = HUD.FB; l.font_size = t[2]; l.pixel_size = 0.0031; l.outline_size = 0; l.position = Vector3(0, 1.72 + t[1], -0.228); l.modulate = Color(0.75, 1.0, 0.85); n.add_child(l)
	var li := OmniLight3D.new(); li.light_color = Color(0.45, 1.0, 0.65); li.light_energy = 1.4; li.omni_range = 4.5; li.position = Vector3(0, 1.7, 0.5); n.add_child(li)
	var sb := StaticBody3D.new(); sb.collision_layer = 1; sb.collision_mask = 0; n.add_child(sb); sb.add_to_group("barrel_like")
	for b in [[Vector3(0, 0.42, 0), Vector3(1.6, 0.85, 0.88)], [Vector3(0, 1.72, -0.28), Vector3(1.3, 0.66, 0.1)]]:
		var c := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = b[1]; c.shape = bx; c.position = b[0]; sb.add_child(c)
	for b in g.bots: b.add_collision_exception_with(sb)   # das Wegenetz kennt die Station nicht

func near_station() -> bool:
	return g.player.alive and stations.any(func(p): return p.distance_to(g.player.global_position) < 2.6)

# ---------------------------------------------------------------- Wellen
# Die Vorschau würfelt keine Gegner aus. Auch der Gast sieht den Plan des Gastgebers.
func boss_count(n: int) -> int:
	return mini(n / 5, 4) if n % 5 == 0 else 0

func count_for(n: int) -> int:
	return mini(5 + n * 2, 44) + boss_count(n)

func outlook() -> String:
	var n := g.wave + 1
	var hint := title(n)
	if next_event: hint = Events.WAVES[next_event]
	if hint.is_empty(): hint = "Infanterie"
	return "%02d   /   %d Gegner   /   %s" % [n, count_for(n), hint]

func briefing() -> String:
	if g.wave_left > 0:
		return "WELLE %02d    /    %d ÜBRIG" % [g.wave, g.wave_left]
	return "IN %02d s    /    WELLE %s" % [ceili(g.wave_t), outlook()]

func state() -> Array:
	return [wave_total, chain, chain_time, dividend, next_event, ready_.keys()]

func apply_state(data: Array) -> void:
	wave_total = data[0]
	chain = data[1]
	chain_time = data[2]
	dividend = data[3]
	next_event = data[4]
	ready_.clear()
	for id in data[5]: ready_[id] = true

func chain_kill() -> void:
	chain += 1
	chain_time = CHAIN_TIME
	if chain % 3 == 0:
		dividend += 100
		ev.pay(100)

func fallen() -> Soldier:
	for h in g.humans():
		if not h.alive: return h
	return null

func rescue_key() -> String:
	var h := fallen()
	return "rescue:%d" % h.nid if h else ""

func compose(n: int) -> Array:
	var c := count_for(n) - boss_count(n); var r := []; var w := [maxi(1, 9 - n), 0 if n < 2 else 4 + n / 3, 0 if n < 3 else 2, 0 if n < 4 else 1 + n / 8, 0 if n < 5 else 1 + n / 10, 0 if n < 7 else n / 3, 0, 0, 0, 0 if n < 9 else 1 + n / 8, 0 if n < 6 else 1 + n / 12]
	if n % 5 == 4: w[SPRENGER] = 8 + n / 2        # Sprengstoffwelle
	elif n > 5 and n % 5 == 2: w[PANZER] = 6 + n / 3     # gepanzerte Welle
	var sum := 0
	for x in w: sum += x
	for i in c:
		var k := randi() % sum; var j := 0
		while k >= w[j]: k -= w[j]; j += 1
		r.append(j)
	for i in boss_count(n): r.insert(mini(3 + i * 5, r.size()), JUGG)
	# Feste Vorhut vor dem zufälligen Rest. Ab Welle 6 kämpfen Sanitäter mit Eskorte.
	if n % 5 == 4: r[0] = SPRENGER; r[2] = SPRENGER
	elif n >= 7 and n % 5 == 2: r[0] = PANZER; r[1] = SANI
	elif n == 2: r[0] = STURM
	elif n == 3: r[0] = BRECHER
	elif n == 6: r[0] = STURM; r[1] = SANI
	if n == 9: r[1] = PHANTOM
	return r
func title(n: int) -> String:
	if n % 5 == 0: return "Juggernaut im Anmarsch"
	if n == 4 or n % 5 == 4: return "Sprengstoffträger, haltet Abstand"
	if n > 5 and n % 5 == 2: return "Panzertrupp mit Sanitäter"
	return {2: "Neu: Sturmsoldaten", 3: "Neu: Brecher mit Schrotflinten", 6: "Neu: Sanitäter heilen ihre Kameraden", 9: "Neu: Phantome, fast unsichtbar"}.get(n, "")

func tick(dt: float) -> void:
	if g.wave_left > 0:
		chain_time = maxf(0.0, chain_time - dt)
		if chain_time == 0.0: chain = 0
		return
	g.wave_t = maxf(0.0, g.wave_t - dt)
	if not g.master: return
	var h := g.humans(); ready_n = h.filter(func(s): return ready_.has(s.nid)).size()
	if ready_n >= h.size() and g.wave_t > 3.0: g.wave_t = 3.0
	if g.wave_t <= 0.0:
		dividend = 0; chain = 0; chain_time = 0.0
		g.wave += 1; queue = compose(g.wave); wave_total = queue.size(); g.wave_left = queue.size(); g.to_spawn = queue.size(); ready_ = {}; ready_n = 0; sp_t = 0.0; g._wave_start(); ev.wave_start(g.wave)

func spawn_next(dt: float) -> void:
	if queue.is_empty(): return
	sp_t -= dt
	if sp_t > 0.0: return
	sp_t = maxf(0.3, 1.0 - g.wave * 0.05)
	var up := g.bots.filter(func(b): return b.team == 1 and b.alive).size()
	if up >= mini(4 + g.wave, 12): return
	for b in g.bots:
		if b.team == 1 and not b.alive and (b.dead_t > 5.0 or not b.model.visible):
			var k: int = queue.pop_front(); var d: Dictionary = KINDS[k]; g.to_spawn = queue.size()
			b.mark(k, d.hp * minf(1.0 + (g.wave - 1) * 0.045, 2.4)); b.skill = clampf(g.skill * 0.7 + g.wave * 0.03, 0.05, 0.95)
			g._spawn(b); b.target = g.human_near(b.global_position); b.last_known = b.target.global_position; b.lost_t = 3; return

## Letzter Gegner gefallen: Prämie, Gefallene zurückholen, Einkaufszeit.
func cleared() -> void:
	var n := g.wave + 1
	g.wave_t = pause_len; ready_ = {}; ev.cleared(g.wave)
	next_event = ""
	if n >= 8 and n % 5 == 3:
		var eligible := Events.WAVES.keys().filter(func(k): return not g.mu.has(k))
		if eligible: next_event = eligible.pick_random()
	for s in g.humans():
		s.money += 300 + 100 * g.wave; s.score += 250 * g.wave
		if not s.alive: g._spawn(s)
	for b in g.bots: if b.team == 0 and b.alive and not b.human: b.hp = b.max_hp

func on_died(v: Soldier, k: Soldier, head: bool) -> void:
	if v.team == 1 and v is Bot:
		ev.died(v, k)
		if v.kind == SPRENGER and not v.boomed:
			v.boomed = true; g.get_tree().create_timer(0.12).timeout.connect(_burst.bind(v.global_position, k if k and k != v else v))
		if k and k != v:
			var p: int = KINDS[maxi(v.kind, 0)].pay * (2 if ev.money2 > 0.0 else 1)
			if k.human:
				k.money += p + (50 if head else 0)
				chain_kill()
			else: for s in g.humans(): s.money += int(p * 0.3)
func _burst(p: Vector3, from: Soldier) -> void:
	if is_instance_valid(from) and not g.over: g.explode(p + Vector3.UP * 0.6, 5.5, 150, from, "Sprengladung", 1.1)
## Sprengstoffträger hat sein Ziel erreicht.
func blow(b: Bot) -> void:
	if b.boomed: return
	b.boomed = true; g.explode(b.global_position + Vector3.UP * 0.8, 5.5, 190, b, "Sprengladung", 1.2)
	if b.alive: b.spawn_t = -9.0; b.hurt(9999, null, "chest", Vector3.UP, "Sprengladung", b.chest())

# ---------------------------------------------------------------- Einkaufen
static func gun_price(id: String) -> int:
	var w: Dictionary = Weapons.LIST[id]
	return {"Pistole": 400, "Maschinenpistole": 1200, "Schrotflinte": 1500, "Sturmgewehr": 1800, "Kampfgewehr": 2200, "Scharfschützengewehr": 2500, "Leichtes MG": 2600, "Präzisionsgewehr": 2200, "Granatwerfer": 3200}[w.cls] + (1000 if w.dmg > 100 else 0)
func price(key: String) -> int:
	if key.begins_with("rescue:"): return RESCUE
	if key == "ammo": return AMMO
	if key == "up": return UPGRADE * (int(g.player.gun().get("lvl", 0)) + 1)
	if key.begins_with("gun:"): return gun_price(key.substr(4))
	for q in GEAR + HELP: if q[0] == key: return q[3]
	return 0
## Leer, wenn der Kauf sinnvoll ist, sonst der Grund dagegen.
func deny(key: String) -> String:
	var p := g.player
	if key == "team_ammo" and g.humans().filter(func(h): return h.alive).size() < 2: return "NUR IM TEAM"
	if key.begins_with("rescue:"): return "" if key == rescue_key() and g.wave_left > 0 else "NICHT VERFÜGBAR"
	match key:
		"ammo": return "" if p.guns.any(func(q): var w := Weapons.eff(q.id, q.att); return q.res < w.res or q.mag < w.mag) else "VOLL"
		"up": return "" if p.gun().get("lvl", 0) < MAX_LVL else "HÖCHSTSTUFE"
		"frag": return "" if p.frags < 4 else "VOLL"
		"smoke": return "" if p.smokes < 3 else "VOLL"
		"armor": return "" if p.armor < 100 else "VOLL"
		"revive", "hp", "fast", "speed": return "" if not perks.has(key) else "AKTIV"
		"squad", "elite": return "" if g.bots.filter(func(b): return b.team == 0 and not b.human and not b.alive).size() >= 3 else "TRUPP VOLL"
	if key.begins_with("gun:") and p.guns.any(func(q): return q.id == key.substr(4)): return "IM BESITZ"
	return ""
func buy(key: String) -> void:
	var c := price(key)
	if c <= 0 or not g.player.alive or g.over or deny(key) != "" or g.player.money < c: return
	if g.master: sell(g.player, key, c)
	else: g.player.money -= c; g.net.sv_buy.rpc_id(1, key, c); changed.emit()
## Läuft beim Gastgeber
func sell(s: Soldier, key: String, c: int) -> void:
	if s == null or c <= 0 or s.money < c or g.over: return
	if key.begins_with("rescue:") or key == "team_ammo":
		if not s.alive or c != price(key) or deny(key) != "": return
		if not stations.any(func(at): return at.distance_to(s.global_position) < 3.5): return
		if key == "team_ammo": ev.tell("team_ammo")
		else: g._spawn(fallen())
	if key in ["squad", "elite"] and not hire(ELITE if key == "elite" else TRUPP, s): return
	s.money -= c
	if s == g.player: got(key)
	else: g.net.sv_got.rpc_id(s.peer, key)
func hire(kind: int, s: Soldier) -> bool:
	var free := g.bots.filter(func(b): return b.team == 0 and not b.human and not b.alive); free.sort_custom(func(a, b): return a.dead_t > b.dead_t)
	if free.size() < 3: return false
	for i in 3:
		var b: Bot = free[i]; b.mark(kind, KINDS[kind].hp); b.skill = 0.6 if kind == TRUPP else 0.85
		g._spawn(b, false, g.nav_point(s.global_position + Vector3(2.4, 0, 0).rotated(Vector3.UP, i * TAU / 3.0 + 0.5)))
	return true
## Wirkung auf den eigenen Spieler
func got(key: String) -> void:
	var p := g.player; Lib.play2d(g, "mag_in", -3, 1.1); Lib.play2d(g, "ui_click", -4, 1.4)
	if key.begins_with("gun:"):
		var o := p._gun(key.substr(4), Settings.camo); p.guns[p.cur] = o; _refresh_gun(p)
	match key:
		"ammo":
			for q in p.guns: var w := Weapons.eff(q.id, q.att); q.mag = w.mag; q.res = w.res
		"up": p.gun()["lvl"] = int(p.gun().get("lvl", 0)) + 1
		"frag": p.frags = 4
		"smoke": p.smokes = 3
		"armor": p.armor = 100.0
		"revive", "fast", "speed": perks[key] = true
		"hp": perks.hp = true; p.max_hp = maxf(p.max_hp, 150.0); p.hp = p.max_hp
	if key.begins_with("ks"): g.have[int(key.substr(2))] += 1
	changed.emit()
func _refresh_gun(p: Player) -> void:
	p.reloading = 0; p.switching = 0; p.switch_to = -1; p.cook = -1; p.shots = 0; p.ads = 0; p.vm.cancel_reload(); p.vm.setup(p.gun().id, p.gun().camo, p.gun().att)

func want_ready() -> void:
	if g.wave_left > 0 or g.over or g.wave_t <= 3.0: return
	if ready_.has(g.player.nid): return
	if g.master: ready_[g.player.nid] = true
	else: g.net.sv_ready.rpc_id(1)
	g.hud.note("BEREIT")

# ---------------------------------------------------------------- Geschützturm und Hubschrauber
func place(kind: String, p: Player) -> bool:
	var pos := Vector3.ZERO
	if kind == "turret":
		pos = g.nav_point(p.global_position - Basis(Vector3.UP, p.yaw).z * 1.5)
		if absf(pos.y - p.global_position.y) > 1.0 or not p.is_on_floor(): g.hud.banner("KEIN PLATZ", "", 1.0); return false
	if g.master: spawn_unit(kind, p.nid, pos, p.yaw)
	else: g.net.sv_unit.rpc_id(1, kind, pos, p.yaw)
	return true
func spawn_unit(kind: String, nid: int, pos: Vector3, yaw: float) -> void:
	uid += 1; unit(uid, kind, nid, pos, yaw)
	if g.net: g.net.tell("unit", [uid, kind, nid, pos, yaw])
func unit(id: int, kind: String, nid: int, pos: Vector3, yaw: float) -> void:
	var n := Node3D.new(); add_child(n); var u := {id = id, kind = kind, nid = nid, n = n, t = 90.0 if kind == "turret" else 45.0, cool = 1.0, burst = 0, aim = Basis(Vector3.UP, yaw) * Vector3.FORWARD, target = null, look_t = 0.0, a = yaw}
	if kind == "turret": _build_turret(n, u); n.global_position = pos; Lib.play3d(g, "bolt", pos, 2, 30, 0.7)
	else: _build_heli(n, u); _fly(u, 0.0)
	units.append(u); g.hud.banner("GESCHÜTZTURM AKTIV" if kind == "turret" else "KAMPFHUBSCHRAUBER ÜBER DEM TERMINAL", "", 2.2)

func _build_turret(n: Node3D, u: Dictionary) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); g.world.box_mesh(st, Transform3D(Basis(), Vector3(0, 0.62, 0)), Vector3(0.13, 0.5, 0.13), 0.02)
	for i in 3: g.world.box_mesh(st, Transform3D(Basis(Vector3.UP, i * TAU / 3) * Basis(Vector3.RIGHT, -0.85), Basis(Vector3.UP, i * TAU / 3) * Vector3(0, 0.24, 0.27)), Vector3(0.06, 0.75, 0.06), 0.012)
	var m := MeshInstance3D.new(); m.mesh = st.commit(); m.material_override = g.world.mats["steel"]; n.add_child(m)
	var h := Node3D.new(); h.position.y = 0.98; n.add_child(h); u.head = h
	var s2 := SurfaceTool.new(); s2.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in [[Vector3(0, -0.02, 0.08), Vector3(0.26, 0.24, 0.42)], [Vector3(-0.24, -0.04, 0.05), Vector3(0.18, 0.26, 0.30)], [Vector3(0.19, 0.03, 0.02), Vector3(0.09, 0.12, 0.2)], [Vector3(0, 0.02, -0.28), Vector3(0.11, 0.11, 0.34)]]: g.world.box_mesh(s2, Transform3D(Basis(), b[0]), b[1], 0.02)
	var m2 := MeshInstance3D.new(); m2.mesh = s2.commit(); m2.material_override = _dark(); h.add_child(m2)
	for x in [-0.03, 0.03]:
		var c := MeshInstance3D.new(); var cy := CylinderMesh.new(); cy.top_radius = 0.018; cy.bottom_radius = 0.021; cy.height = 0.5; c.mesh = cy; c.rotation.x = PI / 2; c.position = Vector3(x, 0.02, -0.62); c.material_override = g.world.mats["steel"]; h.add_child(c)
	var e := MeshInstance3D.new(); var sp := SphereMesh.new(); sp.radius = 0.022; sp.height = 0.044; e.mesh = sp; e.position = Vector3(0.19, 0.04, -0.09); e.material_override = g.world.glow(Color(0.2, 0.7, 1.0), 6.0); h.add_child(e)
	u.muzzle = Vector3(0, 0.02, -0.9); u.name = "Geschützturm"; u.dmg = 26.0; u.rof = 0.11; u.range = 48.0; u.snd = "rifle"
static var _dk: StandardMaterial3D
static func _dark() -> StandardMaterial3D:
	if _dk == null: _dk = StandardMaterial3D.new(); _dk.albedo_color = Color(0.085, 0.095, 0.085); _dk.roughness = 0.72; _dk.metallic = 0.15; _dk.albedo_color = Color(0.17, 0.18, 0.15); _dk.albedo_texture = Lib.noise(); _dk.uv1_triplanar = true; _dk.uv1_scale = Vector3.ONE * 2.2
	return _dk
func _build_heli(n: Node3D, u: Dictionary) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var bx := func(p: Vector3, s: Vector3, b := 0.25, r := Vector3.ZERO): g.world.box_mesh(st, Transform3D(Basis.from_euler(r), p), s, b)
	bx.call(Vector3(0, 0, 0), Vector3(1.7, 1.7, 4.2), 0.5); bx.call(Vector3(0, -0.15, -2.6), Vector3(1.25, 1.15, 2.0), 0.45); bx.call(Vector3(0, 0.95, 0.4), Vector3(1.0, 0.7, 2.6), 0.28); bx.call(Vector3(0, 0.35, 4.6), Vector3(0.42, 0.5, 5.4), 0.16)
	bx.call(Vector3(0, 1.2, 7.2), Vector3(0.14, 2.0, 1.0), 0.05, Vector3(0.45, 0, 0)); bx.call(Vector3(0, 0.45, 6.7), Vector3(2.3, 0.1, 0.7), 0.04); bx.call(Vector3(0, -0.2, 0.3), Vector3(4.6, 0.14, 0.9), 0.05); bx.call(Vector3(0, 1.45, 0.2), Vector3(0.22, 0.5, 0.22), 0.05)
	for s in [-1.0, 1.0]: bx.call(Vector3(s * 1.65, -0.45, 0.2), Vector3(0.5, 0.45, 1.5), 0.18); bx.call(Vector3(s * 0.95, -1.35, 0.0), Vector3(0.1, 0.1, 3.4), 0.03); bx.call(Vector3(s * 0.85, -1.05, -0.9), Vector3(0.08, 0.7, 0.08), 0.02); bx.call(Vector3(s * 0.85, -1.05, 0.9), Vector3(0.08, 0.7, 0.08), 0.02)
	var m := MeshInstance3D.new(); m.mesh = st.commit(); m.material_override = _dark(); n.add_child(m)
	var gl := MeshInstance3D.new(); var sp := SphereMesh.new(); sp.radius = 0.6; sp.height = 1.2; gl.mesh = sp; gl.scale = Vector3(0.95, 0.75, 1.7); gl.position = Vector3(0, 0.35, -2.3); var gm := StandardMaterial3D.new(); gm.albedo_color = Color(0.02, 0.03, 0.04); gm.roughness = 0.06; gm.metallic = 0.6; gl.material_override = gm; n.add_child(gl)
	var ro := Node3D.new(); ro.position = Vector3(0, 1.72, 0.2); n.add_child(ro); u.rotor = ro
	for i in 4:
		var b := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.3, 0.05, 6.0); b.mesh = bm; b.rotation.y = i * PI / 2; b.position = Basis(Vector3.UP, i * PI / 2) * Vector3(0, 0, 3.0); b.material_override = _dark(); ro.add_child(b)
	var tr := Node3D.new(); tr.position = Vector3(0.2, 1.6, 7.4); n.add_child(tr); u.tail = tr
	for i in 2: var b := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.04, 1.9, 0.16); b.mesh = bm; b.rotation.x = i * PI / 2; b.material_override = _dark(); tr.add_child(b)
	for q in [[Vector3(-0.9, -0.6, 1.5), Color(1, 0.1, 0.05)], [Vector3(0.9, -0.6, 1.5), Color(0.1, 1, 0.2)]]: var l := MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = 0.07; s.height = 0.14; l.mesh = s; l.position = q[0]; l.material_override = g.world.glow(q[1], 9.0); n.add_child(l)
	var a := AudioStreamPlayer3D.new(); a.stream = _rotor_snd(); a.unit_size = 22.0; a.max_distance = 220; a.volume_db = 2; a.bus = "SFX"; n.add_child(a); a.play()
	u.muzzle = Vector3(0, -0.9, -3.3); u.name = "Kampfhubschrauber"; u.dmg = 42.0; u.rof = 0.09; u.range = 90.0; u.snd = "heavy"
static var _rs: AudioStreamWAV
static func _rotor_snd() -> AudioStreamWAV:
	if _rs: return _rs
	var n := 22050; var b := PackedByteArray(); b.resize(n * 2); var lp := 0.0; var l2 := 0.0
	for i in n:
		var ph := fposmod(i / float(n) * 14.0, 1.0); var env := exp(-ph * 7.0) * minf(ph * 30.0, 1.0); lp += (randf_range(-1, 1) - lp) * 0.09; l2 += (randf_range(-1, 1) - l2) * 0.35
		b.encode_s16(i * 2, int(clampf((lp * 2.4 + sin(ph * TAU * 3.0) * 0.45) * env + l2 * 0.07 + sin(i / float(n) * TAU * 410.0) * 0.02, -1, 1) * 24000))
	_rs = AudioStreamWAV.new(); _rs.format = AudioStreamWAV.FORMAT_16_BITS; _rs.mix_rate = n; _rs.data = b; _rs.loop_mode = AudioStreamWAV.LOOP_FORWARD; _rs.loop_end = n; return _rs

func _fly(u: Dictionary, dt: float) -> void:
	u.a += dt * 0.27; var p := Vector3(sin(u.a) * 27.0, 21.0, cos(u.a) * 33.0)
	var far := maxf(u.t - 41.0, 0.0) / 4.0 + maxf(4.0 - u.t, 0.0) / 4.0; p += (Vector3(p.x, 0, p.z).normalized() * 90.0 + Vector3.UP * 26.0) * far * far
	var d := Vector3(cos(u.a), 0, -sin(u.a)); var n: Node3D = u.n; n.global_position = p; n.global_basis = Basis(Vector3.UP, atan2(-d.x, -d.z)) * Basis(Vector3.BACK, -0.16) * Basis(Vector3.RIGHT, -0.10)
	(u.rotor as Node3D).rotation.y += dt * 24.0; (u.tail as Node3D).rotation.x += dt * 31.0

func _unit_tick(u: Dictionary, dt: float) -> void:
	u.t -= dt; u.cool -= dt; u.look_t -= dt
	var heli: bool = u.kind == "heli"
	if heli: _fly(u, dt)
	var n: Node3D = u.n; var o: Vector3 = n.global_transform * (u.muzzle if heli else Vector3(0, 1.0, 0))
	if u.look_t <= 0.0:
		u.look_t = 0.25; u.target = null; var bd: float = u.range
		for b in g.bots:
			if b.team == 1 and b.alive and b.chest().distance_to(o) < bd and g.los(o, b.chest()): u.target = b; bd = b.chest().distance_to(o)
	var t: Soldier = u.target
	if t and t.alive:
		var w: Vector3 = (t.chest() - o).normalized(); u.aim = (u.aim as Vector3).slerp(w, 1.0 - exp(-dt * 9.0)).normalized() if (u.aim as Vector3).dot(w) > -0.95 else w
	elif not heli: u.aim = (Vector3(u.aim.x, 0, u.aim.z).normalized() as Vector3).rotated(Vector3.UP, dt * 0.5)
	if not heli: (u.head as Node3D).global_basis = Basis.looking_at(u.aim)
	if not g.master or t == null or not t.alive or u.cool > 0.0 or g.over: return
	if (u.aim as Vector3).angle_to(t.chest() - o) > 0.12: return
	u.burst += 1; u.cool = u.rof if u.burst % 12 else (0.55 if not heli else 1.0)
	var mz: Vector3 = o if heli else (u.head as Node3D).global_transform * u.muzzle; var d: Vector3 = (t.chest() - o).normalized(); var f := FX._look(d); d = (d + f.x * randf_range(-0.02, 0.02) + f.y * randf_range(-0.02, 0.02)).normalized()
	var r := g.ray(o, o + d * 120.0, 1); var L: float = o.distance_to(r.position) if r else 120.0; var h: Dictionary = (t as Bot).hit_ray(o, d, L); var e: Vector3 = h.pos if h else (r.position if r else o + d * L)
	unit_fx(u.id, mz, e, not h.is_empty())
	if g.net: g.net.tell("ushot", [u.id, mz, e, not h.is_empty()])
	if h:
		(t as Bot).flinch(d, h.part, u.dmg); g.deal(t, u.dmg, g.by_id.get(u.nid), h.part, d, u.name, e)
func unit_fx(id: int, mz: Vector3, e: Vector3, flesh: bool) -> void:
	for u in units:
		if u.id == id: Lib.play3d(g, "fire_%s_%d" % [u.snd, randi() % 3], mz, 0 if u.kind == "turret" else 5, 120, 1.15, "Guns")
	g.fx.tracer(mz, e); g.fx.impact("flesh" if flesh else "concrete", e, (mz - e).normalized())

func _process(dt: float) -> void:
	if g == null or g.paused or g.waiting: return
	for u in units.duplicate():
		_unit_tick(u, dt)
		if u.t <= 0.0:
			if u.kind == "turret": g.fx.impact("metal", u.n.global_position + Vector3.UP, Vector3.UP)
			u.n.queue_free(); units.erase(u)
	if g.over: return
	# Die letzten Gegner einer Welle sind auf der Karte zu sehen
	if g.wave_left > 0 and g.wave_left <= 3: g.uav[0] = maxf(g.uav[0], 0.5)
	heal_t -= dt
	for b in g.bots: if b.kind == PHANTOM and b.alive and not g.mu.has("geist"): b.ghost(lerpf(b.ghost_a, 0.0 if b.now() - b.last_shot < 0.7 or b.now() - b.last_hurt < 1.0 or b.global_position.distance_to(g.player.global_position) < 5.0 else 0.9, 1.0 - exp(-dt * 6.0)))
	if heal_t <= 0.0:
		heal_t = 0.8
		for b in g.bots:
			if b.kind != SANI or not b.alive: continue
			for o in g.bots:
				if o != b and o.team == 1 and o.alive and o.hp < o.max_hp and o.global_position.distance_to(b.global_position) < 9.0:
					if g.master: o.hp = minf(o.max_hp, o.hp + 14.0)
					if o.now() - o.last_hurt < 6.0: g.fx.emit("heal", o.chest(), Vector3.UP)
	beep_t -= dt
	if beep_t <= 0.0:
		beep_t = 0.33
		for b in g.bots:
			if b.kind == SPRENGER and b.alive:
				if b.global_position.distance_to(g.player.global_position) < 26: Lib.play3d(g, "beep", b.chest(), 0, 26, 1.9)
				b.blink()
	var p := g.player
	if p.money != last_money:
		if p.money > last_money: g.hud.cash(p.money - last_money)
		last_money = p.money; changed.emit()
	if p.just("ready"): want_ready()
