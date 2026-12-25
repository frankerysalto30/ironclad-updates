extends Node
## Regeln der Modi Frei für alle, Abschuss bestätigt, Stützpunkt und Waffenspiel.
## Der Gastgeber zählt, die anderen PCs zeigen nur an.
const FFA := 4
const KC := 5
const HP := 6
const GG := 7
const LADDER := ["p9", "sk5", "vx10", "m870", "mk16", "m4", "kr47", "rk74", "lm60", "br17", "dm14", "sr7", "gl40", "r357"]
const ZONE_T := 60.0
const TAG_T := 30.0

var g: Game
var tags := {}               # laufende Nummer -> {pos, team, t, node}
var tag_n := 0
var zi := 0
var zt := ZONE_T
var had := 0
var lead := -1
var said := 0

static func solo(m: int) -> bool: return m == FFA or m == GG
static func ladder(lv: float) -> String: return LADDER[clampi(int(lv), 0, LADDER.size() - 1)]

func setup(game: Game) -> void:
	g = game
	if g.mode == HP: g.flags.append({pos = zone(0), own = -1, prog = 0.0, name = "P", node = g._flag_node(zone(0), 5.0), was = -1})
func zone(i: int) -> Vector3: return g.world.zones[i % g.world.zones.size()]

func tick(dt: float) -> void:
	match g.mode:
		KC: _tags(dt)
		HP: _hardpoint(dt)
		GG: _gungame()
	if solo(g.mode): _leader()

## Rangliste in den Modi ohne Teams
func rank() -> Array:
	var l := g.soldiers.duplicate(); l.sort_custom(func(a, b): return a.score > b.score if g.teams[a.team] == g.teams[b.team] else g.teams[a.team] > g.teams[b.team]); return l
func _leader() -> void:
	var l := rank(); var top: int = l[0].team
	if g.teams[top] <= 0.0 or (lead >= 0 and g.teams[lead] >= g.teams[top]): return
	if top == g.player.team: g.hud.banner("DU FÜHRST", "", 1.6); Lib.play2d(g, "beep", -8, 1.4)
	elif lead == g.player.team: g.hud.banner("FÜHRUNG VERLOREN", "%s liegt vorn" % l[0].nick, 1.8); Lib.play2d(g, "beep", -8, 0.7)
	lead = top

# ---------------------------------------------------------------- Tod
func on_died(v: Soldier, k: Soldier, weapon: String) -> void:
	var foe := k and k != v
	if g.mode == KC: tag_n += 1; _drop(tag_n, v)
	if not foe or g.over: return
	if g.mode == GG:
		if g.master:
			if weapon == "Kampfmesser": g.teams[v.team] = maxf(0.0, g.teams[v.team] - 1)
			g.teams[k.team] += 1
		if weapon == "Kampfmesser" and v == g.player: g.hud.note("ZURÜCKGESTUFT")

# ---------------------------------------------------------------- Abschuss bestätigt
func _drop(id: int, v: Soldier) -> void:
	var p := v.global_position; var r := g.ray(p + Vector3.UP * 1.0, p + Vector3.DOWN * 6.0, 1)
	if r: p = r.position
	var n := Node3D.new(); add_child(n); n.global_position = p + Vector3.UP * 0.85
	n.scale = Vector3.ONE * 1.35
	var col := Color(0.25, 0.65, 1.0) if not g.other(v.team) else Color(1.0, 0.72, 0.16)
	var m := StandardMaterial3D.new(); m.albedo_color = col.lerp(Color.WHITE, 0.25); m.metallic = 0.9; m.roughness = 0.28; m.emission_enabled = true; m.emission = col; m.emission_energy_multiplier = 0.9
	for i in 2:
		var mi := MeshInstance3D.new(); var c := CapsuleMesh.new(); c.radius = 0.085; c.height = 0.30; c.radial_segments = 24; c.rings = 6; mi.mesh = c; mi.scale = Vector3(1, 1, 0.12); mi.position = Vector3(-0.045 + i * 0.09, -0.02 * i, i * 0.03); mi.rotation.z = -0.16 + i * 0.32; mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.layers = 2; n.add_child(mi)
	var ring := MeshInstance3D.new(); var t := TorusMesh.new(); t.inner_radius = 0.035; t.outer_radius = 0.045; t.rings = 24; t.ring_segments = 8; ring.mesh = t; ring.position.y = 0.2; ring.rotation.x = PI / 2; ring.material_override = m; ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; ring.layers = 2; n.add_child(ring)
	tags[id] = {pos = p, team = v.team, t = TAG_T, node = n}
	if not g.master: return
	# Der nächste freie Bot jeder Seite holt sie sofort
	for tt in 2:
		var best: Bot = null; var bd := 26.0
		for b in g.bots: if b.alive and not b.puppet and b.team == tt and not b.visible_now and b.global_position.distance_to(p) < bd: best = b; bd = b.global_position.distance_to(p)
		if best and randf() < (0.95 if tt != v.team else 0.2): best.target = null; best.goal = g.nav_point(p); best._path(best.goal)
func _tags(dt: float) -> void:
	for id in tags.keys():
		var q: Dictionary = tags[id]; q.t -= dt; q.node.rotation.y += dt * 2.4; q.node.position.y = q.pos.y + 0.85 + sin(q.t * 2.6) * 0.06; q.node.visible = q.t > 4.0 or fmod(q.t, 0.4) > 0.16
		if not g.master: continue
		if q.t <= 0.0: got(id, 0); continue
		for s in g.soldiers:
			if s.team == q.team and q.t > TAG_T - 2.0: continue   # eigene Marken erst nach zwei Sekunden
			if s.alive and absf(s.global_position.y - q.pos.y) < 1.6 and Vector2(s.global_position.x - q.pos.x, s.global_position.z - q.pos.z).length() < 1.35: got(id, s.nid); break
## Marke eingesammelt (nid 0 = verfallen)
func got(id: int, nid: int) -> void:
	if not tags.has(id): return
	if g.net and g.master: g.net.r_tag.rpc(id, nid)
	var q: Dictionary = tags[id]; tags.erase(id); q.node.queue_free(); var s: Soldier = g.by_id.get(nid)
	if s == null: return
	var ok: bool = s.team != q.team
	if g.master and not g.over:
		if ok: g.teams[s.team] += 1
		s.score += 100 if ok else 50
		if g.teams[s.team] >= g.limit: g._end_team(s.team)
	if s == g.player: g.Orders.on(g, "tag"); var n := 100 if ok else 50; Settings.xp += n; g.hud.points(n, ["ABSCHUSS BESTÄTIGT" if ok else "ABSCHUSS VERWEIGERT"]); Lib.play2d(g, "beep", -5, 1.6 if ok else 1.2)
	elif s.global_position.distance_to(g.player.global_position) < 14: Lib.play3d(g, "beep", q.pos, -8)

# ---------------------------------------------------------------- Stützpunkt
func _hardpoint(dt: float) -> void:
	var f: Dictionary = g.flags[0]; zt = maxf(0.0, zt - dt)
	if g.master and zt <= 0.0: zi += 1; zt = ZONE_T; _moved()
	var c := [0, 0]
	for s in g.soldiers: if s.alive and inside(s): c[s.team] += 1
	f.pl = g.player.alive and inside(g.player)
	if g.master:
		var o: int = f.own; f.prog = 1.0 if c[0] > 0 and c[1] > 0 else 0.0
		if f.prog == 0.0: f.own = 0 if c[0] > 0 else (1 if c[1] > 0 else -1)
		if f.own != o and f.own >= 0 and f.own != had: _taken(f.own)
		if f.own >= 0 and f.prog == 0.0:
			g.teams[f.own] += dt
			for s in g.soldiers:
				if s.alive and s.team == f.own and inside(s): s.set_meta("hp", s.get_meta("hp", 0.0) + dt); if s.get_meta("hp") >= 2.0: s.set_meta("hp", 0.0); s.score += 20
			if g.teams[f.own] >= g.limit: g._end_team(f.own)
	var bad: bool = f.prog > 0.0
	g.flag_color(f, Color(1.0, 0.75, 0.15) if bad else (Color(0.8, 0.8, 0.8) if f.own < 0 else (Color(0.2, 0.6, 1.0) if not g.other(f.own) else Color(1.0, 0.2, 0.13))))
	if zt < 10.5 and ceili(zt) != said: said = ceili(zt); if said == 10: g.hud.note("NEUER STÜTZPUNKT IN 10 SEKUNDEN")
func inside(s: Soldier) -> bool:
	var q: Vector3 = g.flags[0].pos; return Vector2(s.global_position.x - q.x, s.global_position.z - q.z).length() < 5.0 and absf(s.global_position.y - q.y) < 2.5
func _taken(t: int) -> void:
	had = t; var us := not g.other(t); g.hud.banner("STÜTZPUNKT GESICHERT" if us else "STÜTZPUNKT VERLOREN", "", 1.6); Lib.play2d(g, "beep", -6, 1.4 if us else 0.7)
	if us and g.player.alive and inside(g.player): Settings.xp += 100; g.hud.points(100, ["STÜTZPUNKT GESICHERT"]); g.Orders.on(g, "point")
func _moved() -> void:
	var f: Dictionary = g.flags[0]; f.pos = zone(zi); f.own = -1; f.prog = 0.0; f.node.global_position = f.pos; had = -1; said = 0
	g.hud.banner("NEUER STÜTZPUNKT", "Folge der Markierung", 2.4); Lib.play2d(g, "beep", -3, 0.8)
	for b in g.bots: if not b.puppet and not b.visible_now: b.goal = Vector3.ZERO

# ---------------------------------------------------------------- Waffenspiel
func _gungame() -> void:
	var p := g.player; var want := ladder(g.teams[p.team])
	if p.alive and p.guns.size() and p.guns[0].id != want:
		var up := int(g.teams[p.team]); p.give(want)
		if up > 0: g.hud.note("STUFE %d: %s" % [up + 1, Weapons.LIST[want].name])
	if not g.master: return
	for b in g.bots:
		if b.alive and not b.puppet and b.wid != bot_gun(b): b.equip(bot_gun(b))
	for s in g.soldiers: if g.teams[s.team] >= g.limit: g._end_team(s.team); return
func bot_gun(b: Soldier) -> String:
	var w := ladder(g.teams[b.team]); return "sg12" if w == "gl40" else w   # Bots können keine Granatwerfer

# ---------------------------------------------------------------- Bots und Abgleich
func objective(b: Bot) -> Vector3:
	if g.mode == KC:
		var best := Vector3.INF; var bd := 32.0
		for q in tags.values():
			var d: float = b.global_position.distance_to(q.pos) * (1.0 if q.team != b.team else 2.6)
			if d < bd: bd = d; best = q.pos
		if best != Vector3.INF and randf() < 0.9: return g.nav_point(best)
	elif g.mode == HP and randf() < 0.88:
		var a := randf() * TAU; return g.nav_point(g.flags[0].pos + Vector3(cos(a), 0, sin(a)) * randf_range(0.5, 4.2))
	elif solo(g.mode) and randf() < 0.7:
		var best: Soldier = null; var bd := 1e9
		for s in g.soldiers:
			var d := s.global_position.distance_to(b.global_position) * randf_range(0.7, 1.5)
			if s != b and s.alive and d < bd: best = s; bd = d
		if best: return g.nav_point(best.global_position + Vector3(randf_range(-6, 6), 0, randf_range(-6, 6)))
	return Vector3.INF
func sync() -> Array: return [zi, zt]
func apply(d: Array) -> void:
	zt = d[1]
	if d[0] != zi: zi = d[0]; if g.mode == HP: _moved()
