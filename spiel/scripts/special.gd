extends Node3D
## Spezialausrüstung des Spielers: lädt sich mit der Zeit und durch Abschüsse auf.

# Kennung, Name, Erklärung, Ladezeit in Sekunden, Zeichen
const LIST := [
	["haken", "Enterhaken", "Zieht dich zum anvisierten Punkt, auch auf Dächer. Springen löst ihn und schleudert dich weiter.", 13.0, "J"],
	["schub", "Schubdüse", "Kräftiger Sprung nach vorn und oben, auch mitten in der Luft.", 8.0, "^"],
	["stim", "Stimulanz", "Heilt dich sofort und macht dich fünf Sekunden schneller.", 26.0, "+"],
	["sensor", "Herzschlagsensor", "Zeigt Gegner im Umkreis von 30 Metern fünf Sekunden lang durch Wände.", 28.0, "♥"],
	["schock", "Schockladung", "Betäubt Gegner in deiner Nähe für drei Sekunden.", 30.0, "Z"],
	["lock", "Lockvogel", "Wirft einen Sender, der Schüsse nachahmt und Gegner anlockt.", 32.0, "?"],
	["nach", "Nachschub", "Füllt Munition und Granaten sofort auf.", 42.0, "="]]
static func info() -> Array: return LIST[clampi(Settings.special, 0, LIST.size() - 1)]

var g: Game
var charge := 0.6
var rush := 0.0
var rope: MeshInstance3D
var decoys := []        # [Knoten, Restzeit, nächster Schuss, Werfer]
var cur := -1

func setup(game: Game) -> void:
	g = game; rope = MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = 0.009; c.bottom_radius = 0.009; c.height = 1.0; c.radial_segments = 6; rope.mesh = c; rope.visible = false; rope.top_level = true; rope.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; rope.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var m := StandardMaterial3D.new(); m.albedo_color = Color(0.09, 0.09, 0.1); m.metallic = 0.7; m.roughness = 0.4; rope.material_override = m; add_child(rope)
func kill() -> void: charge = minf(1.0, charge + 0.2)

func use() -> void:
	var p := g.player; var q := info()
	if charge < 1.0: g.hud.note("%s LÄDT  %d %%" % [q[1].to_upper(), int(charge * 100)]); return
	match q[0]:
		"haken":
			var o := p.cam.global_position; var r := g.ray(o, o + p.look() * 32.0, 1)
			if r.is_empty() or r.position.distance_to(o) < 2.5: g.hud.note("ZU WEIT WEG" if r.is_empty() else "ZU NAH"); return
			var e: float = 33.6 if g.map_i == 1 else 37.4
			if r.position.y > 4.6 and (absf(r.position.x) > e or absf(r.position.z) > 45.4): g.hud.note("KEIN HALT"); return
			p.hook = r.position + r.normal * 0.35; p.ledge = _ledge(r.position, r.normal); if p.ledge != Vector3.INF: p.hook = p.ledge + r.normal * 0.55 + Vector3.UP * 0.9
			p.hook_t = 0.0; p.crouching = false; p.sliding = 0.0; p.soft = true; Lib.play2d(g, "bolt", -2, 0.7); g.fx.impact(g.surface(r), r.position, r.normal)
		"schub":
			var f := Basis(Vector3.UP, p.yaw) * Vector3(0, 0, -1); p.velocity = f * 9.5 + Vector3.UP * 7.2; p.coyote = 0.0; p.sliding = 0.0; p.crouching = false; p.soft = true; p.add_shake(0.25); Lib.play2d(g, "jet", -8, 2.4); g.fx.emit("ring", p.global_position + Vector3.UP * 0.1, Vector3.UP, 0.35)
		"stim": p.hp = p.max_hp; rush = 5.0; Lib.play2d(g, "heart", -2, 1.4); g.hud.banner("STIMULANZ", "", 1.0)
		"sensor":
			var n := 0
			for s in g.soldiers: if s.team != p.team and s.alive and s.global_position.distance_to(p.global_position) < 30.0: g.hud.pins.append([s, Vector3.ZERO, 5.0]); n += 1
			Lib.play2d(g, "beep", -5, 1.6); g.hud.note("%d GEGNER GEORTET" % n)
		"schock": fire(p, "schock", p.global_position); if g.net: g.net.tell("spec", [p.nid, "schock", p.global_position])
		"lock":
			var r := g.ray(p.eye(), p.eye() + p.look() * 14.0, 1); var at: Vector3 = r.position + r.normal * 0.2 if r else p.eye() + p.look() * 14.0; var d := g.ray(at, at + Vector3.DOWN * 12.0, 1); if d: at = d.position
			fire(p, "lock", at); if g.net: g.net.tell("spec", [p.nid, "lock", at])
		"nach": for w in p.guns: var e := Weapons.eff(w.id, w.att); w.mag = e.mag; w.res = maxi(w.res, e.res)
	if q[0] == "nach": p.frags = maxi(p.frags, 2); p.smokes = maxi(p.smokes, 1); Lib.play2d(g, "bolt", -3); g.hud.note("ALLES AUFGEFÜLLT")
	charge = 0.0

## Kante oberhalb des Treffers, auf die man sich ziehen kann
func _ledge(at: Vector3, n: Vector3) -> Vector3:
	if n.y > 0.6: return Vector3.INF
	var f := Vector3(-n.x, 0, -n.z).normalized()
	for d in [0.45, 0.8]:
		var t: Vector3 = at + f * d + Vector3.UP * 2.6
		if g.ray(at + n * 0.3, at + n * 0.3 + Vector3.UP * 2.6, 1): return Vector3.INF
		if g.ray(at + n * 0.3 + Vector3.UP * 2.6, t, 1): continue
		var r := g.ray(t, t + Vector3.DOWN * 2.5, 1)
		if r and r.normal.y > 0.8 and not g.ray(r.position + Vector3.UP * 0.1, r.position + Vector3.UP * 1.5, 1): return r.position + Vector3.UP * 0.03
	return Vector3.INF

## Wirkung in der Welt, läuft auf allen PCs. Bots steuert nur der Gastgeber.
func fire(who: Soldier, id: String, at: Vector3) -> void:
	if id == "schock":
		g.fx.emit("bping", at + Vector3.UP, Vector3.UP, 0.5); g.fx.emit("ring", at + Vector3.UP * 0.2, Vector3.UP, 0.9); Lib.play3d(g, "explosion_0", at, -12, 40, 1.8); g.player.add_shake(0.3 if who == g.player else 0.1)
		if g.master: for b in g.bots: if b.alive and not b.human and b.team != who.team and b.global_position.distance_to(at) < 10.0 and g.los(at + Vector3.UP * 1.2, b.chest()): b.stun_t = 3.0; b.visible_now = false; b.target = null
	else:
		var n := Node3D.new(); add_child(n); n.global_position = at; var b := MeshInstance3D.new(); var m := BoxMesh.new(); m.size = Vector3(0.16, 0.10, 0.11); b.mesh = m; b.position.y = 0.05; var mt := StandardMaterial3D.new(); mt.albedo_color = Color(0.13, 0.15, 0.11); mt.roughness = 0.5; mt.metallic = 0.4; b.material_override = mt; n.add_child(b)
		var l := OmniLight3D.new(); l.light_color = Color(1.0, 0.6, 0.25); l.light_energy = 0.0; l.omni_range = 4.0; l.position.y = 0.35; n.add_child(l); decoys.append([n, 12.0, 0.6, who, l])

func _process(dt: float) -> void:
	var p := g.player
	if cur != Settings.special: cur = Settings.special; charge = minf(charge, 0.6)
	if g.paused or g.frozen or g.over: rope.visible = false; return
	rush -= dt
	if p.alive and p.hook == Vector3.INF: charge = minf(1.0, charge + dt / info()[3] * (1.0 + 0.3 * p.card("spez")))
	if p.alive and p.just("special"): use()
	rope.visible = p.alive and p.hook != Vector3.INF
	if rope.visible:
		var a: Vector3 = p.cam.global_transform * Vector3(-0.22, -0.24, -0.4); var v := p.hook - a; var y := v.normalized(); var x := y.cross(Vector3.UP if absf(y.y) < 0.95 else Vector3.RIGHT).normalized(); rope.global_transform = Transform3D(Basis(x, v, x.cross(y)), a + v * 0.5)
	for q in decoys.duplicate():
		q[1] -= dt; q[2] -= dt; q[4].light_energy *= exp(-dt * 18.0)
		if q[1] <= 0.0: q[0].queue_free(); decoys.erase(q); continue
		if q[2] <= 0.0:
			q[2] = randf_range(0.09, 0.14) if randf() < 0.75 else randf_range(0.5, 1.1); var at: Vector3 = q[0].global_position; q[4].light_energy = 3.0; Lib.play3d(g, "fire_ak_%d" % (randi() % 3), at + Vector3.UP * 0.3, -3, 50); g.fx.emit("ping", at + Vector3.UP * 0.2, Vector3.UP, 1.0)
			if g.master: for b in g.bots: if b.alive and not b.human and b.team != q[3].team and not b.visible_now and not b.calm and b.lost_t > 0.6 and b.global_position.distance_to(at) < 42.0 and randf() < 0.12: b.target = q[3]; b.last_known = g.nav_point(at + Vector3(randf_range(-2, 2), 0, randf_range(-2, 2))); b.lost_t = 1.7; b.repath = 0.0

func draw(h: HUD, S: Vector2) -> void:
	var q := info(); var c := Vector2(448, S.y - 74); var ok := charge >= 1.0; var col := HUD.GOLD if ok else Color(1, 1, 1, 0.45); var k := h.c
	k.draw_circle(c, 31, Color(0.02, 0.03, 0.04, 0.6)); k.draw_arc(c, 31, 0, TAU, 40, Color(1, 1, 1, 0.14), 4, true); k.draw_arc(c, 31, -PI / 2, -PI / 2 + TAU * charge, 40, col, 4, true)
	h.T(HUD.FB, q[4], c + Vector2(0, 12), 34, col, 1); h.T(HUD.FM, Settings.key("special"), c + Vector2(0, 54), 19, HUD.DIM if not ok else HUD.GOLD, 1)
