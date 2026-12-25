extends Node3D
## Ablauf der Kampagne: Ziele, Kontrollpunkte, Funksprüche, Schleichen, Fundstücke und Sterne. Nur für einen Spieler.

const M := preload("res://scripts/missions.gd")
const FOES := 14
const NAMES := ["Kessler", "Brandt", "Okafor", "Reyes", "Yusuf"]
var g: Game
var mi := 0
var m: Dictionary
var si := -1
var st: Dictionary = {}
var t := 0.0              # Zeit im Schritt
var total := 0.0
var prog := 0.0           # Fortschritt beim Bedienen
var foes: Array[Bot] = []
var lines := []           # wartende Funksprüche
var cur := []             # [Name, Text, Zeit, Dauer]
var check := Vector3.ZERO
var check_yaw := 0.0
var fails := 0
var dead_t := -1.0
var fail_txt := ""
var alarm := false
var alarms := 0
var wave_t := 0.0
var folk := {}            # Name -> Bot
var vip: Bot
var pick := []            # [Knoten, Nummer]
var booms := []
var marker: Node3D
var done_t := -1.0
var boss: Bot
var intro := 0.0
var found := 0
var stars := 0
var arms := []
var near_t := 0.0

static func save(i: int) -> Dictionary: return Settings.camp.get(i, {done = false, stars = 0, intel = 0, best = 0, diff = -1})
static func open_(i: int) -> bool: return i == 0 or save(i - 1).done

func setup(game: Game, i: int) -> void:
	g = game; mi = clampi(i, 0, M.LIST.size() - 1); m = M.LIST[mi]; g.countdown = 6.5; found = save(mi).intel
	for b in g.bots:
		if b.team == g.player.team: folk[b.nick] = b
	for k in m.intel.size(): if not found & (1 << k): _paper(k)
	marker = Node3D.new(); add_child(marker); var c := CylinderMesh.new(); c.top_radius = 0.9; c.bottom_radius = 0.9; c.height = 0.04; var ring := MeshInstance3D.new(); ring.mesh = c; ring.material_override = _beam(true); marker.add_child(ring)
	var b2 := MeshInstance3D.new(); var c2 := CylinderMesh.new(); c2.top_radius = 0.75; c2.bottom_radius = 0.9; c2.height = 5.0; c2.cap_top = false; c2.cap_bottom = false; b2.mesh = c2; b2.position.y = 2.5; b2.material_override = _beam(false); marker.add_child(b2); marker.visible = false

static func _beam(solid: bool) -> Material:
	var sh := Shader.new(); sh.code = "shader_type spatial; render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled; void fragment(){ float a = %s; ALBEDO = vec3(1.0,0.62,0.18)*a*1.4; ALPHA = a; }" % ("0.30*(0.7+0.3*sin(TIME*3.0))" if solid else "pow(UV.y,3.0)*0.42*(0.75+0.25*sin(TIME*3.0))")
	var mt := ShaderMaterial.new(); mt.shader = sh; return mt

func _paper(k: int) -> void:
	var n := Node3D.new(); add_child(n); n.position = floor_(m.intel[k][0]) + Vector3.UP * 0.06
	var b := MeshInstance3D.new(); var q := BoxMesh.new(); q.size = Vector3(0.24, 0.02, 0.32); b.mesh = q; b.rotation.y = k * 1.3; var mt := StandardMaterial3D.new(); mt.albedo_color = Color(0.62, 0.45, 0.22); mt.roughness = 0.8; mt.emission_enabled = true; mt.emission = Color(0.5, 0.32, 0.1); mt.emission_energy_multiplier = 0.5; b.material_override = mt; n.add_child(b)
	var l := OmniLight3D.new(); l.light_color = Color(1.0, 0.75, 0.4); l.light_energy = 0.7; l.omni_range = 2.0; l.position.y = 0.5; n.add_child(l); pick.append([n, k])

func floor_(p: Vector3) -> Vector3: return g.nav_point(p)

# ---------------------------------------------------------------- Beginn
func begin() -> void:
	var p := g.player; g._spawn(p, true, floor_(m.start)); p.yaw = 0.0 if m.start.z > 0 else PI
	if m.has("guns"):
		arms = m.guns.map(func(q): var a: Array = Weapons.fit(q[0], ["", q[1], "", "", ""]); var w := Weapons.eff(q[0], a); return {id = q[0], mag = w.mag, res = w.res, camo = Settings.camo, att = a}); _arm()
	for n in m.ally: _join(n)
	_next()

func _arm() -> void:
	if arms.is_empty(): return
	var p := g.player; p.guns = arms.duplicate(true); p.cur = 0; p.vm.setup(p.guns[0].id, p.guns[0].camo, p.guns[0].att)

func _join(n: String) -> void:
	var b: Bot = folk.get(n)
	if b == null or b.alive: return
	b.max_hp = 260.0; g._spawn(b, true, _beside(g.player.global_position, 2.2)); b.skill = 0.5
func _beside(p: Vector3, d: float) -> Vector3:
	for i in 10:
		var a := randf() * TAU; var q := floor_(p + Vector3(cos(a), 0, sin(a)) * d)
		if absf(q.y - p.y) < 0.8 and q.distance_to(p) > 0.9: return q
	return floor_(p)

func _next() -> void:
	si += 1
	if si >= m.steps.size(): _win(); return
	check = g.player.global_position; check_yaw = g.player.yaw; _enter()

func _enter() -> void:
	st = m.steps[si]; t = 0.0; prog = 0.0; wave_t = 1.5; boss = null; booms = []; near_t = 0.0
	if not (m.get("stealth", false) or st.get("quiet", false)): alarm = true
	elif st.get("quiet", false) or si == 0: alarm = false
	for q in st.get("foes", []): for i in q[2]: _foe(q[1], q[0], 1.6 if q[2] > 1 else 0.0)
	if st.has("boss") and foes.size():
		var all := foes.filter(func(b): return b.alive); boss = all[all.size() - _count(st.foes)]; boss.nick = st.boss; boss.tag.text = st.boss
		if st.has("hp"): boss.max_hp = st.hp; boss.hp = st.hp
	for n in st.get("ally", []): _join(n)
	for k in st.get("give", []): g.have[k] = maxi(g.have[k], 1)
	for i in st.get("boom", []).size(): booms.append([2.0 + i * 2.4, st.boom[i]])
	if st.get("vip_in", false): vip = folk.get(m.get("vip", ""))
	for n in m.ally: if folk.has(n) and not folk[n].alive and folk[n].dead_t > 2.5: _join(n)
	if si == 0 or fails == 0 or not st.has("said"): for q in st.get("say", []): lines.append(q)
	if si > 0: g.hud.toast("NEUES ZIEL", st.txt, "", HUD.GOLD)
func _count(a: Array) -> int:
	var n := 0
	for q in a: n += q[2]
	return n

func _foe(kind: int, at: Vector3, spread: float, hunt := false) -> Bot:
	for b in g.bots:
		if b.team == g.player.team or b.alive or (b.dead_t < 2.5 and b.dead_t > 0.0): continue
		var d: Dictionary = Game.Survival.KINDS[kind]; b.mark(kind, d.hp * [0.8, 1.0, 1.15, 1.3][g.diff]); b.skill = clampf(g.skill * (0.85 if kind == 0 else 1.0), 0.05, 0.95)
		var p := floor_(at) if spread <= 0.0 else _beside(at, spread)
		g._spawn(b, true, p); b.post = p; b.calm = not alarm; b.aim_dir = Basis(Vector3.UP, randf() * TAU) * Vector3.FORWARD; b.susp = 0.0
		if hunt: b.target = g.player; b.last_known = g.player.global_position; b.lost_t = 3.0
		if not foes.has(b): foes.append(b)
		return b
	return null

# ---------------------------------------------------------------- Ablauf
func left() -> int: return foes.filter(func(b): return b.alive).size()
func target_() -> Vector3:
	if st.has("p"): return floor_(st.p)
	return Vector3.INF

func tick(dt: float) -> void:
	_talk(dt)
	if done_t >= 0.0:
		done_t += dt
		if done_t > 1.2 and lines.is_empty() and cur.is_empty(): done_t = -99.0; g._end(true)
		return
	if done_t < -50.0: return
	if dead_t >= 0.0:
		dead_t += dt
		if dead_t > 4.0 or (dead_t > 0.8 and g.player.just("use")): _retry()
		return
	if si < 0: begin(); return
	total += dt; t += dt; var p := g.player
	for q in pick.duplicate():
		if q[0].position.distance_to(p.global_position) < 1.5:
			found |= 1 << q[1]; q[0].queue_free(); pick.erase(q); Settings.xp += 150; g.hud.toast("FUNDSTÜCK %d VON %d" % [_bits(found), m.intel.size()], "Nachzulesen im Kampagnenmenü", "+150 EP", HUD.GOLD); _store_intel(); lines.append(["Fundstück", m.intel[q[1]][1]])
	for q in booms.duplicate():
		q[0] -= dt
		if q[0] <= 0.0: booms.erase(q); var bp := floor_(q[1]); g._boom(bp, 7.0, 1.5); if bp.distance_to(p.global_position) < 4.5: p.hurt(35, null, "chest", Vector3.UP, "Explosion", bp)
	near_t -= dt
	if near_t <= 0.0:
		near_t = 1.5
		for b: Bot in folk.values():
			if b.alive and not b.visible_now and (b.goal == Vector3.ZERO or b.goal.distance_to(p.global_position) > 11.0): b.goal = Vector3.ZERO; b.path = PackedVector3Array(); b.target = null if b.lost_t > 3.0 else b.target
			if b.alive and b.global_position.distance_to(p.global_position) > 48.0: var bp := _beside(p.global_position - p.look() * 6.0, 2.0); b.global_position = bp; b.reset_physics_interpolation()
	if st.get("vip", false) and vip and not vip.alive: _fail("%s IST GEFALLEN" % vip.nick.to_upper()); return
	if st.has("limit") and t > st.limit: _fail("DIE ZEIT IST ABGELAUFEN"); return
	var tp := target_(); var d := tp.distance_to(p.global_position) if tp != Vector3.INF else 0.0; var ok := false
	marker.visible = tp != Vector3.INF and st.t in ["go", "use", "choice"]
	if marker.visible: marker.global_position = tp + Vector3.UP * 0.05
	match st.t:
		"go": ok = d < st.r and (not st.get("vip", false) or vip == null or vip.global_position.distance_to(p.global_position) < 14.0)
		"kill": ok = left() == 0 and t > 1.0
		"use":
			if d < 2.0 and p.act("use"): prog += dt / st.time
			else: prog = maxf(0.0, prog - dt * 0.5)
			ok = prog >= 1.0
			if ok and st.get("arm", false): arms = []; p.guns = [p._gun(Settings.primary, Settings.camo), p._gun(Settings.secondary, Settings.camo)]; p.cur = 0; p.vm.setup(p.guns[0].id, p.guns[0].camo, p.guns[0].att); g.hud.note("DEINE WAFFEN SIND ZURÜCK")
			if ok and st.get("vip_in", false) and vip: vip.max_hp = 420.0; g._spawn(vip, true, _beside(p.global_position, 1.6)); vip.skill = 0.3
		"hold":
			if d < st.r: prog += dt / st.time
			wave_t -= dt
			if wave_t <= 0.0 and prog < 0.93:
				wave_t = 1.1
				if left() < st.up: var fr: Array = st.from.filter(func(q): return q.distance_to(p.global_position) > 11.0 and not g.los(p.eye(), q + Vector3.UP * 1.4)); _foe(st.kinds.pick_random(), (fr if fr else st.from).pick_random(), 2.0, true)
			ok = prog >= 1.0
		"choice":
			if d < st.r:
				if p.just("use"): Settings.fate[st.key] = "a"; ok = true
				elif p.just("melee"): Settings.fate[st.key] = "b"; ok = true
	if ok: Lib.play2d(g, "streak", -9, 1.35); Settings.xp += 100; _next()

func _talk(dt: float) -> void:
	if cur:
		cur[2] += dt
		if cur[2] > cur[3]: cur = []
	elif lines:
		var q: Array = lines.pop_front(); cur = [q[0], q[1], 0.0, 1.6 + q[1].length() * 0.052]
		if q[0] != "Fundstück": Lib.play2d(g, "beep", -24, 1.7)

func _bits(n: int) -> int: return (n & 1) + (n >> 1 & 1) + (n >> 2 & 1)

# ---------------------------------------------------------------- Scheitern und Kontrollpunkte
func fallen() -> void: fails += 1; dead_t = 0.0; fail_txt = ""; cur = []; lines = []
func _fail(s: String) -> void:
	fails += 1; dead_t = 0.0; fail_txt = s; cur = []; lines = []; Lib.play2d(g, "streak", -4, 0.6)
func _retry() -> void:
	dead_t = -1.0; fail_txt = ""
	for b in foes:
		if b.alive or b.model.visible: b.alive = false; b.model.visible = false; b.tag.visible = false; b.shape.disabled = true; b.dead_t = 50.0; b.sim.physical_bones_stop_simulation(); b.sim.active = false; if b.gun: b.gun.visible = false
	foes.clear()
	for q in g.grenades.duplicate(): if is_instance_valid(q): q.queue_free()
	g.grenades.clear(); g._spawn(g.player, true, floor_(check)); g.player.yaw = check_yaw; _arm()
	for b: Bot in folk.values(): if b.alive: b.hp = b.max_hp; b.global_position = _beside(g.player.global_position, 2.0); b.reset_physics_interpolation()
	if st.get("vip", false) and vip and not vip.alive: vip.max_hp = 420.0; g._spawn(vip, true, _beside(g.player.global_position, 1.6))
	alarm = false; _enter(); lines = []

func _win() -> void:
	marker.visible = false; done_t = 0.0; st = {t = "end", txt = ""}
	if m.has("twist"): for q in (M.END_A if Settings.fate.get(m.twist, "a") == "a" else M.END_B): lines.append(q)
	var s: Dictionary = save(mi).duplicate(); stars = 1 + int(fails == 0) + int(total <= m.par)
	Settings.xp += 1200 if not s.done else 400
	s.done = true; s.stars = maxi(s.stars, stars); s.best = int(total) if s.best == 0 else mini(s.best, int(total)); s.diff = maxi(s.diff, g.diff); s.intel = found; Settings.camp[mi] = s; Settings.save_cfg()
func _store_intel() -> void:
	var s: Dictionary = save(mi).duplicate(); s.intel = found; Settings.camp[mi] = s; Settings.save_cfg()

# ---------------------------------------------------------------- Schleichen
func raise(b: Bot, why := "ALARM AUSGELÖST") -> void:
	if alarm: return
	alarm = true; alarms += 1; g.hud.banner(why, "Sie wissen, dass du hier bist", 2.4)
	for i in 3: g.get_tree().create_timer(i * 0.45).timeout.connect(func(): Lib.play2d(g, "beep", -6, 0.62))
	for q in foes: if q.alive: q.calm = false; q.target = g.player; q.last_known = floor_(g.player.global_position); q.lost_t = 2.6; q.repath = 0.0
	if m.get("stealth", false): for i in 3: _foe(1, Vector3(0, 0.1, -30) if g.player.global_position.z > 0 else Vector3(0, 0.1, 30), 3.0, true)
func on_died(v: Soldier) -> void:
	if v == g.player: fallen(); return
	if alarm or not v is Bot or v.team == g.player.team: return
	for b in foes:
		if b != v and b.alive and b.calm and b.global_position.distance_to(v.global_position) < 16.0 and g.los(b.eye(), v.global_position + Vector3.UP): _later(b); return
func _later(b: Bot) -> void:
	await g.get_tree().create_timer(1.1, false).timeout
	if is_instance_valid(b) and b.alive: raise(b, "LEICHE ENTDECKT")

func objective(b: Bot) -> Vector3:
	if b.team == g.player.team: return floor_(g.player.global_position + Vector3(randf_range(-6, 6), 0, randf_range(-6, 6)))
	if b.calm: return floor_(b.post + Vector3(randf_range(-6, 6), 0, randf_range(-6, 6)))
	if st.get("t", "") == "hold" or t > 40.0: return floor_(g.player.global_position + Vector3(randf_range(-4, 4), 0, randf_range(-4, 4)))
	return floor_(b.post + Vector3(randf_range(-7, 7), 0, randf_range(-7, 7)))

# ---------------------------------------------------------------- Anzeige
func draw(h: HUD, S: Vector2) -> void:
	var c := h.c; var p := g.player; var mid := S * 0.5
	if g.countdown > 0.0:
		var el := 6.5 - g.countdown; var al := clampf(g.countdown * 1.6, 0, 1); c.draw_rect(Rect2(Vector2.ZERO, S), Color(0.0, 0.004, 0.01, clampf(1.6 - el * 0.32, 0.25, 1.0) * al))
		h.T(HUD.FB, "MISSION %d" % (mi + 1), Vector2(110, S.y - 330), 34, h.a_(HUD.GOLD, al)); h.T(HUD.FB, m.name.to_upper(), Vector2(110, S.y - 250), 92, h.a_(HUD.WHITE, al))
		for i in m.place.size():
			var n := clampi(int((el - 0.7 - i * 1.1) * 26.0), 0, m.place[i].length()); if n > 0: h.T(HUD.FM, m.place[i].substr(0, n) + ("_" if n < m.place[i].length() else ""), Vector2(112, S.y - 196 + i * 38), 29, h.a_(HUD.DIM, al))
		return
	if dead_t >= 0.0:
		c.draw_rect(Rect2(Vector2.ZERO, S), Color(0.05, 0.0, 0.0, clampf(dead_t, 0, 0.55))); h.T(HUD.FB, fail_txt if fail_txt else "GEFALLEN", mid, 78, HUD.RED, 1); h.T(HUD.FS, Settings.key("use") + "   VOM LETZTEN KONTROLLPUNKT WEITER", mid + Vector2(0, 58), 28, HUD.GOLD, 1); return
	if st.is_empty(): return
	if st.t != "end":
		var x := 40.0; var y := 272.0; var w := maxf(300.0, HUD.FS.get_string_size(st.txt, 0, -1, 26).x + 40); h.skew(Rect2(x, y, w, 72), Color(0.02, 0.03, 0.04, 0.6), 5); c.draw_rect(Rect2(x, y, 4, 72), HUD.GOLD)
		h.T(HUD.FM, "ZIEL %d VON %d" % [si + 1, m.steps.size()], Vector2(x + 18, y + 26), 20, HUD.GOLD); h.T(HUD.FS, st.txt, Vector2(x + 18, y + 57), 26)
		var yy := y + 102
		if st.t == "kill": h.T(HUD.FM, "%d GEGNER ÜBRIG" % left(), Vector2(x + 18, yy), 23, HUD.RED); yy += 30
		if st.has("limit"): var r := maxf(0.0, st.limit - t); h.T(HUD.FB, "%d:%02d" % [int(r) / 60, int(r) % 60], Vector2(mid.x, 96), 58, HUD.RED if r < 20 else HUD.WHITE, 1)
		if m.get("stealth", false) or st.get("quiet", false): h.T(HUD.FM, "ENTDECKT" if alarm else "UNENTDECKT", Vector2(x + 18, yy), 23, HUD.RED if alarm else HUD.BLUE)
	var tp := target_()
	if tp != Vector3.INF and st.t != "end":
		var q := h._proj(p, tp + Vector3.UP * (2.0 if st.t != "hold" else 3.0), S); var d := tp.distance_to(p.global_position)
		if q != Vector2.INF and not (st.t == "hold" and d < st.r):
			q = q.clamp(Vector2(90, 90), S - Vector2(90, 220)); var al := 0.35 if q.distance_to(mid) < 110 else 0.95; var pts := PackedVector2Array([q + Vector2(0, -17), q + Vector2(17, 0), q + Vector2(0, 17), q + Vector2(-17, 0)]); c.draw_colored_polygon(pts, h.a_(HUD.GOLD, al)); h.T(HUD.FM, "%d m" % int(d), q + Vector2(0, 42), 21, h.a_(HUD.WHITE, al), 1)
		if st.t == "use" and d < 2.0 or st.t == "hold":
			var by := S.y * 0.70; if st.t == "use" and prog <= 0.0: h.T(HUD.FB, Settings.key("use") + "   GEDRÜCKT HALTEN", Vector2(mid.x, by), 30, HUD.GOLD, 1)
			else:
				h.T(HUD.FS, "%d %%" % int(prog * 100) if st.t == "use" or d < st.r else "ZURÜCK IN DEN BEREICH", Vector2(mid.x, by), 27, HUD.WHITE if st.t == "use" or d < st.r else HUD.RED, 1); c.draw_rect(Rect2(mid.x - 170, by + 12, 340, 8), Color(0, 0, 0, 0.6)); c.draw_rect(Rect2(mid.x - 170, by + 12, 340 * clampf(prog, 0, 1), 8), HUD.GOLD)
		if st.t == "choice" and d < st.r:
			for i in 2:
				var bx := mid.x - 330 + i * 340; var by := S.y * 0.60; c.draw_rect(Rect2(bx, by, 320, 92), Color(0.02, 0.03, 0.04, 0.85)); c.draw_rect(Rect2(bx, by, 320, 3), HUD.GOLD); h.T(HUD.FB, Settings.key(["use", "melee"][i]), Vector2(bx + 160, by + 38), 32, HUD.GOLD, 1); h.T(HUD.FB, [st.a, st.b][i], Vector2(bx + 160, by + 74), 30, HUD.WHITE, 1)
	if boss and boss.alive:
		h.T(HUD.FB, boss.nick.to_upper(), Vector2(mid.x, 52), 32, HUD.RED, 1); c.draw_rect(Rect2(mid.x - 260, 64, 520, 10), Color(0, 0, 0, 0.65)); c.draw_rect(Rect2(mid.x - 260, 64, 520 * clampf(boss.hp / boss.max_hp, 0, 1), 10), HUD.RED)
	# Verdacht der Wachen
	for b in foes:
		if b.alive and b.calm and b.susp > 0.02: var q := h._proj(p, b.global_position + Vector3.UP * 2.2, S); if q != Vector2.INF: c.draw_arc(q, 15, -PI / 2, -PI / 2 + TAU * clampf(b.susp / 0.5, 0, 1), 24, HUD.GOLD, 5, true); h.T(HUD.FB, "?", q + Vector2(0, 9), 25, HUD.WHITE, 1)
	say(h, S)

func say(h: HUD, S: Vector2) -> void:
	if cur.is_empty(): return
	var c := h.c; var y := S.y - 128.0; var al := clampf(minf(cur[2] * 6.0, (cur[3] - cur[2]) * 4.0), 0, 1); var col: Color = {"Drago": HUD.RED, "Brandt": Color(0.95, 0.7, 0.45), "Fundstück": HUD.GOLD}.get(cur[0], HUD.BLUE); var L := []; var a := ""
	for w in cur[1].split(" "):
		if HUD.FS.get_string_size(a + " " + w, 0, -1, 29).x > 800.0: L.append(a); a = w
		else: a = (a + " " + w).strip_edges()
	L.append(a); y -= (L.size() - 1) * 36.0; var hh := 44.0 + L.size() * 36.0; c.draw_rect(Rect2(S.x * 0.5 - 430, y - 34, 860, hh), Color(0.01, 0.015, 0.02, 0.62 * al)); h.T(HUD.FB, cur[0].to_upper(), Vector2(S.x * 0.5, y - 4), 24, h.a_(col, al), 1)
	for i in L.size(): h.T(HUD.FS, L[i], Vector2(S.x * 0.5, y + 32 + i * 36), 29, h.a_(HUD.WHITE, al), 1)

func draw_end(h: HUD, S: Vector2, et: float) -> void:
	var c := h.c; var mid := S * 0.5
	for i in 3:
		var a := clampf((et - 0.6 - i * 0.45) * 4.0, 0, 1); star(c, Vector2(mid.x - 150 + i * 150, S.y * 0.37), 58 + (1 - a) * 40, h.a_(HUD.GOLD, a) if i < stars else Color(1, 1, 1, 0.14))
	var q := [["GESCHAFFT", ""], ["OHNE FEHLVERSUCH", "Fehlversuche: %d" % fails], ["UNTER %d:%02d" % [m.par / 60, m.par % 60], "Zeit: %d:%02d" % [int(total) / 60, int(total) % 60]]]
	for i in 3: h.T(HUD.FS, q[i][0], Vector2(mid.x - 300 + i * 300, S.y * 0.50), 27, HUD.WHITE, 1); h.T(HUD.FM, q[i][1], Vector2(mid.x - 300 + i * 300, S.y * 0.50 + 32), 23, HUD.DIM, 1)
	h.T(HUD.FM, "FUNDSTÜCKE   %d VON %d          ABSCHÜSSE   %d          KOPFSCHÜSSE   %d" % [_bits(found), m.intel.size(), g.player.kills, g.heads], Vector2(mid.x, S.y * 0.64), 27, HUD.GOLD, 1)
static func star(c: CanvasItem, p: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10: pts.append(p + Vector2.from_angle(-PI / 2 + i * PI / 5) * (r if i % 2 == 0 else r * 0.42))
	c.draw_colored_polygon(pts, col)
