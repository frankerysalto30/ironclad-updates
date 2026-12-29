class_name HUD
extends CanvasLayer
## Gesamte Einblendung im Gefecht, von Hand gezeichnet.

const FM := preload("res://assets/font/BarlowCondensed-Medium.ttf")
const FS := preload("res://assets/font/BarlowCondensed-SemiBold.ttf")
const FB := preload("res://assets/font/BarlowCondensed-Bold.ttf")
const BLUE := Color(0.42, 0.78, 1.0)
static var RED := Color(1.0, 0.31, 0.22)
const GOLD := Color("#ffc260")
const ICE := Color("#62e3da")
const INK := Color("#07121ec9")
const WHITE := Color(0.95, 0.96, 0.97)
const DIM := Color(0.78, 0.82, 0.86, 0.75)

var game: Game
var c: Control
var map: Control
var map_vp: SubViewport
var post: ShaderMaterial
var blood: ShaderMaterial
var blood_r: ColorRect
var scope_m: ShaderMaterial
var scope_r: ColorRect
var hit_t := 0.0
var hit_kill := false
var hit_head := false
var dmg_dirs := []     # [Vector3 dir, t]
var feeds := []        # [k, v, weapon, head, t]
var pops := []         # [text, t]
var pop_pts := 0
var pop_t := 0.0
var nums := []         # [pos, dmg, head, t, off]
var ban := ["", "", 0.0, 0.0]
var end := {}
var low := 0.0
var beat := 0.0
var fps := 60.0
var icons := {}
var scope_a := 0.0
var hp_lag := 100.0

func _ready() -> void:
	layer = 5
	var bb := ColorRect.new(); post = ShaderMaterial.new(); post.shader = preload("res://shaders/post.gdshader"); bb.material = post; _full(bb)
	scope_r = ColorRect.new(); scope_m = ShaderMaterial.new(); scope_m.shader = preload("res://shaders/scope.gdshader"); scope_r.material = scope_m; scope_r.visible = false
	var bc := BackBufferCopy.new(); bc.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT; add_child(bc); _full(scope_r)
	blood_r = ColorRect.new(); blood = ShaderMaterial.new(); blood.shader = preload("res://shaders/blood.gdshader"); blood.set_shader_parameter("noise_tex", Lib.noise()); blood_r.material = blood; _full(blood_r)
	for id in Weapons.LIST: icons[Weapons.LIST[id].name] = load("res://assets/icons/%s.png" % id) if ResourceLoader.exists("res://assets/icons/%s.png" % id) else null
	c = Control.new(); _full(c); c.draw.connect(_draw_all)
	_bake_map()
	map = Control.new(); map.clip_contents = true; map.position = Vector2(40, 40); map.size = Vector2(290, 220); add_child(map); map.mouse_filter = Control.MOUSE_FILTER_IGNORE; map.draw.connect(_draw_map); apply()

## Übernimmt die Anzeige-Einstellungen, auch mitten im Gefecht.
func apply() -> void:
	RED = Settings.FOE_COLS[Settings.foe_col]; var k: float = Settings.hud_scale; var vs := c.get_viewport_rect().size
	c.set_anchors_preset(Control.PRESET_TOP_LEFT); c.position = Vector2.ZERO; c.scale = Vector2(k, k); c.size = vs / k; c.modulate.a = Settings.hud_alpha; map.scale = c.scale; map.position = Vector2(40, 40) * k; map.modulate.a = Settings.hud_alpha; Settings.apply_post(post)

func _full(n: Control) -> void:
	add_child(n); n.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); n.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _bake_map() -> void:
	map_vp = SubViewport.new(); map_vp.size = Vector2i(800, 960); map_vp.transparent_bg = true; map_vp.render_target_update_mode = SubViewport.UPDATE_ONCE; map_vp.disable_3d = true; add_child(map_vp)
	var m := Control.new(); m.size = Vector2(800, 960); map_vp.add_child(m)
	m.draw.connect(func():
		m.draw_rect(Rect2(0, 0, 800, 960), Color(0.35, 0.39, 0.42, 0.55))
		for r: Rect2 in game.world.halls: m.draw_rect(Rect2(400 + r.position.x * 10, 480 + r.position.y * 10, r.size.x * 10, r.size.y * 10), Color(0.62, 0.66, 0.69, 0.35))
		for pass_ in 2:
			for f in game.world.foot:
				var x: Transform3D = f[0]; var s: Vector3 = f[1]
				m.draw_set_transform(Vector2(400 + x.origin.x * 10, 480 + x.origin.z * 10), -x.basis.get_euler().y)
				var r := Rect2(-s.x * 5, -s.z * 5, s.x * 10, s.z * 10)
				if pass_ == 0: m.draw_rect(r.grow(2.0), Color(0.05, 0.07, 0.08, 0.55))
				else: m.draw_rect(r, Color(0.80, 0.84, 0.87, 0.95) if s.y > 2.0 else Color(0.62, 0.67, 0.70, 0.85)))

# ---------------------------------------------------------------- Ereignisse
func hit(killed: bool, headshot: bool) -> void:
	if hit_t > 0.1 and hit_kill and not killed: return
	hit_t = 0.42 if killed else 0.24; hit_kill = killed; hit_head = headshot
	if Settings.vol_hit > 0.01: Lib.play2d(game, "hit", (-3 if not headshot else -1) + linear_to_db(Settings.vol_hit), randf_range(0.97, 1.03) if not headshot else 1.3)
func damaged(dmg: float, dir: Vector3) -> void:
	dmg_dirs.append([dir, 1.4]); if dmg_dirs.size() > 6: dmg_dirs.pop_front()
func scope(a: float) -> void: scope_a = clampf(a, 0, 1)
func feed(k: Soldier, v: Soldier, w: String, head: bool) -> void:
	feeds.append([k, v, w, head, 6.0]); if feeds.size() > 6: feeds.pop_front()
func points(n: int, lines: Array) -> void:
	pop_pts = (pop_pts if pop_t > 0 else 0) + n; pop_t = 2.6
	for l in lines: pops.push_front([l, 2.6])
	while pops.size() > 4: pops.pop_back()
## Schnelle Treffer auf denselben Gegner zählen in einer Zahl hoch.
func dmg_num(p: Vector3, d: float, head: bool, who: Object = null) -> void:
	if not Settings.show_dmg: return
	for n in nums:
		if n[5] == who and who and n[3] > 0.25: n[0] = p; n[1] += int(round(d)); n[2] = n[2] or head; n[3] = 0.95; n[6] = 1.0; return
	nums.append([p, int(round(d)), head, 0.95, randf_range(-8, 8), who, 1.0])
var note_s := ""
var note_t := 0.0
func note(s: String) -> void: note_s = s; note_t = 1.6
var toasts := []
func toast(a: String, b: String, x: String, col: Color) -> void:
	toasts.append([a, b, x, col, 0.0]); Lib.play2d(game, "streak", -8, 1.25)
func _toast(S: Vector2) -> void:
	if toasts.is_empty(): return
	var q: Array = toasts[0]; var al := clampf(minf(q[4] * 5.0, (3.6 - q[4]) * 3.0), 0, 1); var w := maxf(FS.get_string_size(q[1], 0, -1, 25).x, FB.get_string_size(q[0], 0, -1, 34).x) + 210.0
	var x := S.x * 0.5 - w * 0.5; var y := S.y * 0.70 + (1.0 - al) * 24.0; c.draw_rect(Rect2(x, y, w, 84), Color(0.02, 0.03, 0.04, 0.78 * al)); c.draw_rect(Rect2(x, y, 5, 84), a_(q[3], al))
	T(FB, q[0], Vector2(x + 26, y + 38), 34, a_(q[3], al)); T(FS, q[1], Vector2(x + 26, y + 68), 25, a_(WHITE, al)); T(FB, q[2], Vector2(x + w - 24, y + 55), 36, a_(GOLD, al), 2)
const Rec := preload("res://scripts/record.gd")
var meds := []          # [Kennung, Alter]
func medal(id: String) -> void:
	meds.append([id, -0.12 * meds.size()]); if meds.size() > 6: meds.pop_front()
func _meds(S: Vector2) -> void:
	var n := meds.size(); var dt := get_process_delta_time()
	for i in n:
		var q: Array = meds[i]; q[1] += dt
		if q[1] < 0.0: continue
		var al := clampf(minf(q[1] * 7.0, (2.4 - q[1]) * 3.0), 0, 1); var k := 1.0 + pow(maxf(0.0, 1.0 - q[1] * 6.0), 2.0) * 1.1; var p := Vector2(S.x * 0.5 + (i - (n - 1) * 0.5) * 118.0, S.y * 0.315)
		Rec.badge(c, p, 30.0 * k, q[0], al); T(FS, Rec.MEDALS[q[0]][0], p + Vector2(0, 54), 20, a_(WHITE, al), 1)
	meds = meds.filter(func(q): return q[1] < 2.4)
func banner(a: String, b: String, t: float) -> void: ban = [a, b, t, t]
func result(win: bool, bonus: int) -> void: end = {win = win, bonus = bonus, t = 0.0}

func _process(dt: float) -> void:
	if not game or not game.player: return
	var p = game.player
	hit_t -= dt; note_t -= dt; ban[2] -= dt; pop_t -= dt
	for d in dmg_dirs: d[1] -= dt
	dmg_dirs = dmg_dirs.filter(func(d): return d[1] > 0)
	for f in feeds: f[4] -= dt
	feeds = feeds.filter(func(f): return f[4] > 0 and is_instance_valid(f[1]))
	for q in pops: q[1] -= dt
	pops = pops.filter(func(q): return q[1] > 0)
	for n in nums: n[3] -= dt; n[6] = maxf(0.0, n[6] - dt * 6.0); n[0] += Vector3.UP * dt * 0.35
	nums = nums.filter(func(n): return n[3] > 0)
	hp_lag = move_toward(hp_lag, p.hp, dt * 60) if p.hp < hp_lag else p.hp
	var tl := clampf(1.0 - p.hp / (p.max_hp * 0.75), 0, 1) if p.alive else (0.0 if game.rp.on else 1.0)
	low = lerpf(low, tl, 1.0 - exp(-dt * 6.0))
	post.set_shader_parameter("hurt", low * 0.8); post.set_shader_parameter("dead", 0.0 if p.alive or game.rp.on else 1.0)
	blood.set_shader_parameter("amt", low); blood_r.visible = low > 0.02
	scope_r.visible = scope_a > 0.0; scope_m.set_shader_parameter("amt", scope_a); scope_m.set_shader_parameter("sway", Vector2(p.vm.sway.y, p.vm.sway.x) * 0.2 if "sway" in p.vm and p.vm.sway is Vector2 else Vector2.ZERO)
	if p.alive and p.hp < 35:
		beat -= dt
		if beat < 0: beat = 0.85; Lib.play2d(game, "heart", -4)
	if end: end.t += dt
	if toasts:
		toasts[0][4] += dt
		if toasts[0][4] > 3.6: toasts.pop_front()
	fps = lerpf(fps, 1.0 / maxf(dt, 0.0001), 0.05)
	map.visible = p.alive and end.is_empty() and Settings.show_map and not (game.cp and game.countdown > 0)
	if not c.size.is_equal_approx(c.get_viewport_rect().size / c.scale): c.size = c.get_viewport_rect().size / c.scale
	c.queue_redraw(); map.queue_redraw()

# ---------------------------------------------------------------- Zeichnen
func T(f: Font, s: String, pos: Vector2, size: int, col := WHITE, al := 0, sh := true) -> float:
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var q := pos - Vector2(w * al * 0.5, 0)
	if sh: c.draw_string(f, q + Vector2(1.5, 2), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0, 0, 0, 0.55 * col.a))
	c.draw_string(f, q, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
	return w
func icon(n: String, r: Rect2, col := WHITE) -> void:
	if icons.get(n):
		c.draw_texture_rect(icons[n], Rect2(r.position + Vector2(1.5, 2), r.size), false, Color(0, 0, 0, 0.5 * col.a)); c.draw_texture_rect(icons[n], r, false, col)
func a_(col: Color, a: float) -> Color: return Color(col.r, col.g, col.b, col.a * clampf(a, 0, 1))
func skew(r: Rect2, col: Color, k := 8.0) -> void:
	c.draw_colored_polygon(PackedVector2Array([r.position + Vector2(k, 0), Vector2(r.end.x + k, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), col)

func _draw_all() -> void:
	if not game or not game.player: return
	var S = c.size; var p = game.player; var mid = S * 0.5
	if end: _draw_end(S); _toast(S); return
	if game.cp and (game.countdown > 0 or not p.alive): game.cp.draw(self, S); return
	if game.rp.on: game.rp.draw(self, S); return
	if p.alive:
		_marks(p, S); _cross(p, mid); _ammo(p, S); _health(p, S); _streaks(p, S); game.sx.draw(self, S)
		for d in dmg_dirs:
			var v: Vector3 = p.cam.global_basis.inverse() * (-d[0]); var an := atan2(v.x, -v.z); var al := clampf(d[1], 0, 1)
			c.draw_arc(mid, 190, an - PI / 2 - 0.30, an - PI / 2 + 0.30, 24, a_(Color(0.9, 0.08, 0.04), al * 0.35), 26, true)
			c.draw_arc(mid, 186, an - PI / 2 - 0.22, an - PI / 2 + 0.22, 24, a_(RED, al), 7, true)
		for g in game.grenades:
			if is_instance_valid(g) and g.kind == "frag" and g.global_position.distance_to(p.global_position) < 8:
				var v: Vector3 = p.cam.global_basis.inverse() * (g.global_position - p.cam.global_position); var q = mid + Vector2(v.x, v.z).normalized() * 150
				c.draw_circle(q, 19, Color(0, 0, 0, 0.5)); c.draw_arc(q, 19, 0, TAU, 32, RED, 2.5, true); T(FB, "!", q + Vector2(0, 11), 30, RED, 1)
	else: _dead(p, S)
	if game.cp: game.cp.draw(self, S)
	else: _score(S)
	_feed(S); _pops(mid); _toast(S); if meds: _meds(S)
	if game.sv: _sv(p, S); game.sv.ev.draw(self, S)
	if ban[2] > 0:
		var al = minf(minf(ban[2] * 2.5, 1), (ban[3] - ban[2]) * 5.0); var y = S.y * 0.23; var o := (1 - clampf(al, 0, 1)) * 30
		var w := maxf(FB.get_string_size(ban[0], 0, -1, 58).x, FS.get_string_size(ban[1], 0, -1, 27).x)
		c.draw_rect(Rect2(mid.x - w * 0.5 - 60, y - 56, w + 120, 74 + (34 if ban[1] else 0)), Color(0.02, 0.03, 0.04, 0.42 * al)); c.draw_rect(Rect2(mid.x - 40, y - 58, 80, 3), a_(GOLD, al))
		T(FB, ban[0], Vector2(mid.x + o, y), 58, a_(WHITE, al), 1)
		if ban[1]: T(FS, ban[1], Vector2(mid.x - o, y + 34), 27, a_(DIM, al), 1)
	if game.waiting: T(FS, "WARTE AUF MITSPIELER", Vector2(mid.x, mid.y - 90), 40, GOLD, 1)
	elif game.countdown > 0:
		T(FM, "GEFECHT BEGINNT IN", Vector2(mid.x, mid.y - 120), 30, DIM, 1); var fr := fposmod(game.countdown, 1.0); T(FB, str(ceili(game.countdown)), Vector2(mid.x, mid.y - 20), int(96 + fr * 26), GOLD, 1)
	if Input.is_action_pressed("score") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or p.auto_drive.has("board"): if not game.cp: _board(S, S.y * 0.16)
	if Settings.show_fps: T(FM, "%d FPS" % int(fps), Vector2(S.x - 24, 32), 22, DIM, 2)

func _cross(p: Player, m: Vector2) -> void:
	var w := p.wd(); var a := p.ads
	if hit_t > 0 and Settings.show_hit:
		# Springt groß auf und zieht sich zusammen, bei Abschüssen mit rotem Ring
		var k := hit_t / (0.42 if hit_kill else 0.24); var col := RED if hit_kill else (GOLD if hit_head else WHITE); var pop := pow(k, 4.0); var g := 8.0 + pop * (12.0 if hit_kill else 7.0); var ln := 11.0 + pop * 6.0 + (4.0 if hit_kill or hit_head else 0.0); var th := 3.6 if hit_kill else 2.8; var al := minf(k * 2.2, 1.0)
		for d in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			c.draw_line(m + d * (g - 1), m + d * (g + ln * 0.75 + 1), Color(0, 0, 0, 0.5 * al), th + 2.6, true); c.draw_line(m + d * g, m + d * (g + ln * 0.75), a_(col, al), th, true)
		if hit_kill: c.draw_arc(m, 26 + (1 - k) * 26, 0, TAU, 40, a_(RED, k * k * 0.8), 2.5, true)
	if a > 0.6 or p.vm.sprint > 0.6 or p.throwing > 0: return
	var al := (1 - a / 0.6) * (1 - p.vm.sprint)
	var mv := Vector2(p.velocity.x, p.velocity.z).length()
	var sp: float = w.hip * (1.0 + mv * 0.09 + (0.9 if not p.is_on_floor() else 0.0) + p.spread) * (0.72 if p.crouching else 1.0)
	var r := tan(deg_to_rad(sp if Settings.xh_dyn else w.hip * 0.8)) / tan(deg_to_rad(p.cam.fov * 0.5)) * m.y
	xh(c, m, r, RED if _aimed(p) else Settings.XH_COLS[Settings.xh_col], al, w.has("pellets"))
static func xh(ci: CanvasItem, m: Vector2, r: float, base: Color, al: float, ring := false) -> void:
	var col := Color(base, 0.92 * al); var bk := Color(0, 0, 0, 0.45 * al); var k: float = Settings.xh_size; var t: float = 2.2 * Settings.xh_thick; var st: int = Settings.xh_style
	if st == 2: ci.draw_circle(m, 3.0 * k + 1.2, bk); ci.draw_circle(m, 3.0 * k, col); return
	if ring or st == 3:
		for i in 4: ci.draw_arc(m, r, i * PI / 2 + 0.35, (i + 1) * PI / 2 - 0.35, 16, bk, t + 2.3, true); ci.draw_arc(m, r, i * PI / 2 + 0.35, (i + 1) * PI / 2 - 0.35, 16, col, t, true)
	else:
		for d in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
			if st == 4 and d == Vector2.UP: continue
			ci.draw_line(m + d * (r - 1), m + d * (r + 12 * k + 1), bk, t + 2.3); ci.draw_line(m + d * r, m + d * (r + 12 * k), col, t)
	if st != 0: ci.draw_circle(m, 1.0 + t * 0.5, bk); ci.draw_circle(m, t * 0.75, col)
func _aimed(p: Player) -> bool:
	var f := -p.cam.global_basis.z
	for s in game.soldiers:
		if s.team != p.team and s.alive:
			var v = s.chest() - p.cam.global_position; var t = v.dot(f)
			if t > 0 and t < 60 and (v - f * t).length() < 0.42 and s is Bot and s.visible_from_player(): return true
	return false

func _ammo(p: Player, S: Vector2) -> void:
	var w := p.wd(); var g := p.gun(); var x := S.x - 60; var y := S.y - 62
	var frac: float = float(g.mag) / w.mag; var col := WHITE if frac > 0.3 else (GOLD if g.mag > 0 else RED)
	skew(Rect2(x - 484, y - 104, 510, 166), Color("#06111c99"), 14)
	c.draw_rect(Rect2(x + 13, y - 92, 3, 104), ICE if frac > 0.3 else col)
	var rw := T(FM, str(g.res), Vector2(x, y), 38, DIM, 2)
	c.draw_line(Vector2(x - rw - 14, y - 40), Vector2(x - rw - 22, y + 4), Color(1, 1, 1, 0.35), 2, true)
	T(FB, str(g.mag), Vector2(x - rw - 34, y + 4), 82, col, 2)
	# Magazinbalken
	var n: int = w.mag; var bw := 300.0; var gap := 2.0 if n <= 32 else 1.0; var cw := bw / n
	for i in n: c.draw_rect(Rect2(x - bw + i * cw, y + 20, cw - gap, 6), a_(col, 0.95) if i < g.mag else Color(1, 1, 1, 0.16))
	T(FS, w.name.to_upper() + ("  +%d" % g.lvl if g.get("lvl", 0) > 0 else ""), Vector2(x, y - 74), 27, WHITE, 2); T(FM, {auto = "VOLLAUTOMATIK", semi = "EINZELFEUER", bolt = "REPETIERER", pump = "VORDERSCHAFT", burst = "DREIERSALVE"}[w.mode], Vector2(x, y + 50), 19, DIM, 2)
	icon(w.name, Rect2(x - 460, y - 96, 192, 64), a_(WHITE, 0.95)); if p.guns.size() > 1: icon(Weapons.LIST[p.guns[1 - p.cur].id].name, Rect2(x - 440, y - 30, 126, 42), a_(WHITE, 0.4))
	var gx := x - 250
	for q in [[Settings.key("frag"), "GRANATE", p.frags], [Settings.key("smoke"), "RAUCH", p.smokes]]:
		var al := 1.0 if q[2] > 0 else 0.3; T(FM, "%s  %s" % [q[0], q[1]], Vector2(gx, y + 50), 19, a_(DIM, al), 2); T(FB, str(q[2]), Vector2(gx + 9, y + 50), 21, a_(GOLD, al)); gx -= 130
	if note_t > 0: T(FB, note_s, Vector2(x, y - 112), 24, a_(GOLD, note_t * 2), 2)
	if g.mag == 0 and g.res == 0: T(FB, "KEINE MUNITION", Vector2(S.x * 0.5, S.y * 0.62), 26, RED, 1)
	elif g.mag <= w.mag * 0.25 and p.reloading <= 0 and g.res > 0: T(FB, Settings.key("reload") + "   NACHLADEN", Vector2(S.x * 0.5, S.y * 0.62), 26, a_(GOLD, 0.65 + 0.35 * sin(p.now() * 8)), 1)
	if p.reloading > 0 and p.ads < 0.3:
		var k := 1 - p.reloading / maxf(p.reload_full, 0.01); c.draw_rect(Rect2(S.x * 0.5 - 60, S.y * 0.60, 120, 4), Color(0, 0, 0, 0.5)); c.draw_rect(Rect2(S.x * 0.5 - 60, S.y * 0.60, 120 * k, 4), WHITE)
	if w.has("scope") and p.ads > 0.9: T(FM, Settings.key("sprint") + "   LUFT ANHALTEN", Vector2(S.x * 0.5, S.y - 120), 21, a_(DIM, 0.8), 1); c.draw_rect(Rect2(S.x * 0.5 - 80, S.y - 108, 160, 4), Color(0, 0, 0, 0.6)); c.draw_rect(Rect2(S.x * 0.5 - 80, S.y - 108, 160 * p.breath, 4), WHITE)
	if p.cook > 0 and p.throw_kind == "frag": c.draw_arc(S * 0.5, 34, -PI / 2, -PI / 2 + TAU * p.cook / 3.0, 40, RED if p.cook < 1 else GOLD, 4, true)
	var pk = game.near_pickup()
	if pk and not (game.sv and game.sv.near_station()): var nm: String = Weapons.LIST[pk.id].name; T(FB, Settings.key("use") + "   %s AUFNEHMEN" % nm.to_upper(), Vector2(S.x * 0.5, S.y * 0.68), 25, WHITE, 1); icon(nm, Rect2(S.x * 0.5 - 96, S.y * 0.69, 192, 64))

func _health(p: Player, S: Vector2) -> void:
	var x := 60.0; var y := S.y - 62; var k := p.hp / p.max_hp; var w := 330.0; var col := WHITE if k > 0.45 else (GOLD if k > 0.25 else RED)
	if p.jug > 0: col = GOLD
	skew(Rect2(x - 22, y - 51, w + 38, 88), Color("#06111c99"), 8)
	T(FS, "DU", Vector2(x, y - 14), 27); T(FM, "%s %d%s" % [Rec.rank().to_upper(), Settings.level(), "  P%d" % Settings.prestige if Settings.prestige else ""], Vector2(x + 38, y - 14), 21, DIM); T(FB, str(ceili(p.hp)), Vector2(x + w, y - 14), 30, col, 2)
	skew(Rect2(x, y, w, 12), Color(0, 0, 0, 0.5), 4); skew(Rect2(x, y, w * clampf(hp_lag / p.max_hp, 0, 1), 12), Color(1, 0.3, 0.2, 0.7), 4); skew(Rect2(x, y, w * k, 12), col, 4)
	if p.armor > 0: skew(Rect2(x, y + 17, w * p.armor / 100.0, 7), BLUE, 3)
	if p.jug > 0: T(FB, "JUGGERNAUT  %d s" % ceili(p.jug), Vector2(x, y - 50), 25, GOLD)

## Einblendungen des Überlebensmodus: Geld, Kaufstation, Boss, gekaufte Unterstützung
var cash_n := 0
var cash_t := 0.0
func cash(n: int) -> void: cash_n = (cash_n if cash_t > 0 else 0) + n; cash_t = 1.8
static func eur(n: int) -> String:
	var s := str(n); return (s.substr(0, s.length() - 3) + "." + s.substr(s.length() - 3) if n >= 1000 else s) + " $"
func _sv(p: Player, S: Vector2) -> void:
	var x := 40.0; var y := 322.0; cash_t -= get_process_delta_time()
	skew(Rect2(x, y, 286, 40), Color(0.02, 0.03, 0.04, 0.55), 5); T(FB, eur(p.money), Vector2(x + 16, y + 31), 31, Color(0.55, 1.0, 0.65))
	if cash_t > 0: T(FB, "+" + eur(cash_n), Vector2(x + 272, y + 30), 26, a_(GOLD, cash_t * 2), 2)
	var sv := game.sv
	var cx := S.x * 0.5
	if game.wave_left <= 0 and game.wave_t > 0 and not game.frozen and not game.over:
		var n: int = game.humans().size()
		var prompt := Settings.key("ready") + "   BEREIT MELDEN"
		if sv.ready_.has(p.nid): prompt = "DU BIST BEREIT"
		if n > 1: prompt += "    /    %d VON %d" % [sv.ready_n, n]
		if game.wave_t <= 3: prompt = "ANGRIFF STEHT BEVOR"
		if sv.dividend > 0: prompt += "      +%s TEAMPRÄMIE" % eur(sv.dividend)
		var tint := RED if game.wave_t <= 5 else ICE
		skew(Rect2(cx - 405, 16, 810, 85), INK)
		T(FB, sv.briefing().to_upper(), Vector2(cx, 51), 27, WHITE, 1)
		T(FS, prompt, Vector2(cx, 84), 22, tint, 1)
		c.draw_rect(Rect2(cx - 400, 98, 800 * clampf(game.wave_t / (12.0 if game.wave == 0 else sv.pause_len), 0, 1), 3), tint)
	elif game.wave_left > 0 and not game.over:
		if sv.chain_time > 0:
			skew(Rect2(40, 372, 286, 38), INK)
			T(FB, "SERIE  ×%d" % sv.chain, Vector2(56, 400), 24, ICE)
			var reward := "+100 $" if sv.chain % 3 == 0 else "%d / 3" % (sv.chain % 3)
			T(FS, reward, Vector2(312, 400), 22, GOLD, 2)
			c.draw_rect(Rect2(40, 410, 286 * sv.chain_time / sv.CHAIN_TIME, 3), ICE)
		if p.alive and sv.fallen():
			T(FS, "KAUFSTATION    /    " + sv.fallen().nick.to_upper() + " ZURÜCKHOLEN    " + eur(sv.RESCUE), Vector2(cx, 124), 23, GOLD, 1)
	for b in game.bots:
		if b.kind == Game.Survival.JUGG and b.alive:
			var w := 620.0; var bx := S.x * 0.5 - w * 0.5; T(FB, "JUGGERNAUT", Vector2(S.x * 0.5, 46), 30, RED, 1); c.draw_rect(Rect2(bx - 2, 58, w + 4, 16), Color(0, 0, 0, 0.6)); c.draw_rect(Rect2(bx, 60, w * clampf(b.hp / b.max_hp, 0, 1), 12), RED); break
	if not p.alive: return
	if game.sv.near_station(): T(FB, Settings.key("use") + "   KAUFSTATION", Vector2(S.x * 0.5, S.y * 0.70), 30, GOLD, 1)
	var near := INF
	for q in game.sv.stations: near = minf(near, q.distance_to(p.global_position))
	for q in game.sv.stations:
		var sc := _proj(p, q + Vector3.UP * 2.5, S); var d: float = q.distance_to(p.global_position)
		if sc == Vector2.INF or d < 4 or d > near + 0.1: continue
		sc = sc.clamp(Vector2(60, 60), S - Vector2(60, 220)); var al := 0.9 if game.wave_left <= 0 else 0.45
		c.draw_circle(sc, 17, Color(0.02, 0.05, 0.03, 0.7 * al)); c.draw_arc(sc, 17, 0, TAU, 28, a_(Color(0.55, 1.0, 0.65), al), 2.2, true); T(FB, "$", sc + Vector2(0, 9), 26, a_(Color(0.55, 1.0, 0.65), al), 1); T(FM, "%d m" % int(d), sc + Vector2(0, 38), 18, a_(DIM, al), 1)
	for u in game.sv.units:
		if u.kind == "turret":
			var sc := _proj(p, u.n.global_position + Vector3.UP * 1.6, S)
			if sc != Vector2.INF: T(FM, "TURM  %d s" % ceili(u.t), sc, 19, a_(BLUE, 0.8), 1)

func _streaks(p: Player, S: Vector2) -> void:
	if game.mode == Game.Modes.GG:
		var lv := int(game.teams[p.team]); var L: Array = Game.Modes.LADDER
		for i in 3:
			if lv + i >= L.size(): break
			var yy := S.y * 0.5 + 40 + i * 62; var xx := S.x - 60; skew(Rect2(xx - 236, yy - 34, 236, 46), Color(0.35, 0.22, 0.02, 0.6) if i == 0 else Color(0.02, 0.03, 0.04, 0.5), 6)
			T(FB, str(lv + i + 1), Vector2(xx - 220, yy - 2), 26, GOLD if i == 0 else a_(DIM, 0.7)); icon(Weapons.LIST[L[lv + i]].name, Rect2(xx - 150, yy - 32, 126, 42), a_(WHITE, 0.95 if i == 0 else 0.4))
		return
	if not game.mode in Game.SERIES + [2, 8]: return
	if game.mode in [2, 8]:
		var k := 0
		for i in 5:
			if game.have[i] <= 0: continue
			var yy := S.y * 0.5 + 10 + k * 56; var xx := S.x - 60; k += 1
			skew(Rect2(xx - 216, yy - 34, 216, 46), Color(0.35, 0.22, 0.02, 0.6), 6); T(FS, Game.STREAKS[i][0] + ("  x%d" % game.have[i] if game.have[i] > 1 else ""), Vector2(xx - 204, yy - 4), 23, GOLD); T(FB, "[%s]" % Settings.key("ks%d" % (i + 1)), Vector2(xx - 8, yy - 4), 23, GOLD, 2)
		return
	for i in 3:
		var y := S.y * 0.5 + 40 + i * 62; var x := S.x - 60; var need: int = Game.STREAKS[i][1]; var r: bool = game.have[i] > 0; var col := GOLD if r else a_(DIM, 0.55)
		skew(Rect2(x - 176, y - 34, 176, 46), Color(0.02, 0.03, 0.04, 0.5) if not r else Color(0.35, 0.22, 0.02, 0.6), 6)
		T(FS, Game.STREAKS[i][0], Vector2(x - 162, y - 6), 23, col); T(FB, "[%s]" % Settings.key("ks%d" % (i + 1)) if r else "%d/%d" % [mini(p.streak, need), need], Vector2(x - 8, y - 6), 23, col, 2)
		if not r: c.draw_rect(Rect2(x - 176, y + 9, 176.0 * minf(1, float(p.streak) / need), 3), a_(GOLD, 0.8))

func _marks(p: Player, S: Vector2) -> void:
	for f in game.flags:
		var q: Vector3 = f.pos + Vector3.UP * 3.0; var col: Color = WHITE if f.own < 0 else (BLUE if not game.other(f.own) else RED); var sc := _proj(p, q, S)
		if game.mode == Game.Modes.HP: if f.prog > 0: col = GOLD
		if sc == Vector2.INF: continue
		sc = sc.clamp(Vector2(90, 90), S - Vector2(90, 220)); var near: bool = sc.distance_to(S * 0.5) < 130; var al := 0.35 if near else 0.92
		var pts := PackedVector2Array([sc + Vector2(0, -25), sc + Vector2(25, 0), sc + Vector2(0, 25), sc + Vector2(-25, 0)]); c.draw_colored_polygon(pts, Color(0.02, 0.03, 0.04, 0.6 * al)); pts.append(pts[0]); c.draw_polyline(pts, a_(col, al), 2.5, true)
		T(FB, f.name, sc + Vector2(0, 11), 31, a_(col, al), 1); T(FM, "%d m" % int(p.global_position.distance_to(f.pos)), sc + Vector2(0, 46), 19, a_(DIM, al), 1)
	for q in game.mx.tags.values():
		var foe: bool = q.team != p.team; var sc := _proj(p, q.pos + Vector3.UP * 1.45, S); var d: float = q.pos.distance_to(p.global_position)
		if sc == Vector2.INF or d > 40: continue
		var col := GOLD if foe else BLUE; var al := clampf(1.2 - d / 40.0, 0.25, 0.9); c.draw_circle(sc, 11, Color(0.02, 0.03, 0.04, 0.6 * al)); c.draw_arc(sc, 11, 0, TAU, 24, a_(col, al), 2, true); c.draw_circle(sc, 4, a_(col, al)); T(FM, "%d m" % int(d), sc + Vector2(0, 30), 17, a_(DIM, al), 1)
	if game.mode == Game.Modes.HP and p.alive and game.flags.size():
		var f: Dictionary = game.flags[0]; var tx := "UMKÄMPFT" if f.prog > 0 else ("DU HÄLTST DEN STÜTZPUNKT" if f.own == p.team else "")
		if f.get("pl", false) and tx: T(FB, tx, Vector2(S.x * 0.5, S.y * 0.72), 28, GOLD if f.prog > 0 else BLUE, 1)
	for f in game.flags:
		if game.mode == 1 and f.get("pl", false) and (f.own != p.team or absf(f.prog) < 1):
			var m := Vector2(S.x * 0.5, S.y * 0.72); T(FB, "EROBERE " + f.name, m, 26, WHITE, 1); c.draw_rect(Rect2(m.x - 110, m.y + 12, 220, 8), Color(0, 0, 0, 0.55)); var k: float = f.prog * (1.0 if p.team == 0 else -1.0); c.draw_rect(Rect2(m.x, m.y + 12, 110 * k, 8) if k > 0 else Rect2(m.x + 110 * k, m.y + 12, -110 * k, 8), BLUE if k > 0 else RED); c.draw_rect(Rect2(m.x - 1, m.y + 8, 2, 16), WHITE)
	_pins(p, S)
	# Lebensbalken über getroffenen Gegnern
	for b in game.bots if Settings.show_bars else []:
		if b.team == p.team or not b.alive or p.now() - b.last_hurt > 3.0: continue
		var q := _proj(p, b.global_position + Vector3.UP * (2.0 if not b.crouch else 1.45), S)
		if q == Vector2.INF or not b.visible_from_player(): continue
		var bw := 74.0; var fr := clampf(b.hp / b.max_hp, 0, 1); var al := clampf(3.0 - (p.now() - b.last_hurt), 0, 1)
		c.draw_rect(Rect2(q.x - bw / 2 - 2, q.y - 2, bw + 4, 11), Color(0, 0, 0, 0.6 * al)); c.draw_rect(Rect2(q.x - bw / 2, q.y, bw * fr, 7), a_(RED if fr < 0.4 else WHITE, al))
	for n in nums:
		var sc := _proj(p, n[0], S); if sc != Vector2.INF: T(FB, str(n[1]), sc + Vector2(30 + n[4], -20), int((36 if n[2] else 29) * (1.0 + 0.45 * n[6] * n[6])), a_(GOLD if n[2] else WHITE, n[3] * 3.0), 1)
func _proj(p: Player, w: Vector3, S: Vector2) -> Vector2:
	if p.cam.is_position_behind(w): return Vector2.INF
	return p.cam.unproject_position(w) * (S / Vector2(p.cam.get_viewport().get_visible_rect().size))

func _score(S: Vector2) -> void:
	var x := 40.0; var y := 272.0
	if game.mode == 2:
		var fighting := game.wave_left > 0
		var stage := game.wave if fighting else game.wave + 1
		var left := "%d ÜBRIG" % game.wave_left if fighting else "AUSRÜSTEN"
		skew(Rect2(x, y, 286, 44), INK, 5)
		T(FB, "WELLE %02d" % stage, Vector2(x + 16, y + 32), 30, GOLD)
		T(FS, left, Vector2(x + 272, y + 31), 23, WHITE, 2)
		if fighting:
			var ratio := clampf(float(game.wave_left) / maxi(1, game.sv.wave_total), 0, 1)
			c.draw_rect(Rect2(x, y + 44, 286 * ratio, 4), RED if game.wave_left <= 3 else ICE)
		return
	if Game.Modes.solo(game.mode):
		var L: Array = game.mx.rank(); var pl: int = L.find(game.player) + 1; var top: Soldier = L[1] if pl == 1 else L[0]
		for t in 2:
			var o: Soldier = game.player if t == 0 else top; var col := BLUE if t == 0 else RED; var yy := y + t * 36; var k: float = game.teams[o.team] / game.limit
			skew(Rect2(x, yy, 286, 31), Color(0.02, 0.03, 0.04, 0.55), 5); skew(Rect2(x, yy, 286 * clampf(k, 0, 1), 31), a_(col, 0.45), 5)
			T(FB, str(int(game.teams[o.team]) + (1 if game.mode == Game.Modes.GG else 0)), Vector2(x + 14, yy + 25), 27); T(FM, "PLATZ %d" % pl if t == 0 else o.nick.to_upper(), Vector2(x + 274, yy + 23), 20, DIM, 2)
	else: for t in 2:
		var tm: int = game.player.team if t == 0 else 1 - game.player.team
		var col := BLUE if t == 0 else RED; var yy := y + t * 36; var k: float = game.teams[tm] / game.limit
		skew(Rect2(x, yy, 286, 31), Color(0.02, 0.03, 0.04, 0.55), 5); skew(Rect2(x, yy, 286 * clampf(k, 0, 1), 31), a_(col, 0.45), 5)
		T(FB, str(int(game.teams[tm])), Vector2(x + 14, yy + 25), 27); T(FM, "WIR" if t == 0 else "GEGNER", Vector2(x + 274, yy + 23), 20, DIM, 2)
	var s := maxi(0, int(game.time_left)); T(FS, "%d:%02d" % [s / 60, s % 60], Vector2(x + 14, y + 102), 29, WHITE if s > 30 else RED); T(FM, "ZIEL %d" % game.limit if game.mode != Game.Modes.GG else "%d WAFFEN" % game.limit, Vector2(x + 280, y + 101), 20, DIM, 2)
	if game.mode == Game.Modes.HP: T(FM, "WECHSEL IN %d" % ceili(game.mx.zt), Vector2(x + 14, y + 130), 21, GOLD if game.mx.zt < 10 else DIM)

func _feed(S: Vector2) -> void:
	var y := S.y - 200
	for i in range(feeds.size() - 1, -1, -1):
		var f: Array = feeds[i]; var al := minf(f[4], 1.0); var x := 60.0; var k: Soldier = f[0]; var v: Soldier = f[1]
		if (k and k.is_player) or v.is_player: c.draw_rect(Rect2(x - 10, y - 25, 4, 32), a_(GOLD, al))
		if k and is_instance_valid(k) and k != v: x += T(FS, k.nick, Vector2(x, y), 24, a_(BLUE if not game.other(k.team) else RED, al)) + 12
		if icons.get(f[2]): icon(f[2], Rect2(x, y - 25, 96, 32), a_(WHITE, al)); x += 106
		else: x += T(FM, "[%s]" % f[2], Vector2(x, y), 21, a_(DIM, al)) + 12
		if f[3]: c.draw_arc(Vector2(x + 9, y - 9), 8, 0, TAU, 20, a_(GOLD, al), 2, true); c.draw_circle(Vector2(x + 9, y - 9), 2.5, a_(GOLD, al)); x += 28
		T(FS, v.nick, Vector2(x, y), 24, a_(BLUE if not game.other(v.team) else RED, al)); y -= 34

func _pops(m: Vector2) -> void:
	if pop_t <= 0: return
	var al := minf(pop_t * 2, 1.0); var k := maxf(0, (pop_t - 2.4) / 0.2)
	T(FB, "+%d" % pop_pts, m + Vector2(78, -34), int(44 + k * 18), a_(GOLD, al))
	for i in pops.size(): T(FS, pops[i][0], m + Vector2(80, -2 + i * 27), 23, a_(WHITE if i == 0 else DIM, minf(pops[i][1] * 2, 1)))

func _dead(p: Player, S: Vector2) -> void:
	c.draw_rect(Rect2(0, 0, S.x, 110), Color(0, 0, 0, 0.7)); c.draw_rect(Rect2(0, S.y - 190, S.x, 190), Color(0, 0, 0, 0.7)); var y := S.y - 120
	if p.killer and p.killer != p and is_instance_valid(p.killer):
		T(FM, "AUSGESCHALTET VON", Vector2(S.x * 0.5, y - 28), 23, DIM, 1); T(FB, p.killer.nick.to_upper(), Vector2(S.x * 0.5, y + 24), 54, RED, 1)
		var nm: String = p.killer.w.name if p.killer is Bot else ""; icon(nm, Rect2(S.x * 0.5 + 190, y - 34, 192, 64)); T(FS, nm, Vector2(S.x * 0.5 + 400, y + 8), 25)
		T(FM, "%d LP übrig" % ceili(maxf(p.killer.hp, 0)), Vector2(S.x * 0.5 - 190, y + 8), 25, DIM, 2)
	else: T(FB, "GEFALLEN", Vector2(S.x * 0.5, y + 14), 54, RED, 1)
	if game.mode == 2 and not game.over: T(FS, "RÜCKKEHR AN DER KAUFSTATION ODER ZUR NÄCHSTEN WELLE", Vector2(S.x * 0.5, y + 78), 28, GOLD, 1)
	if game.respawn.has(p): T(FS, Settings.key("use") + "   SOFORT WEITERSPIELEN          AUTOMATISCH IN %d" % ceili(maxf(game.respawn[p], 0)), Vector2(S.x * 0.5, y + 78), 28, GOLD, 1)

func _board(S: Vector2, y0: float) -> void:
	var w := 1080.0; var x := (S.x - w) * 0.5
	var so: bool = Game.Modes.solo(game.mode); var two = game.mode != 2 and not so; var cw := (w - 24) * 0.5 if two else w
	for t in (2 if two else 1):
		var tm: int = game.player.team if t == 0 else 1 - game.player.team
		var xx = x + t * (cw + 24); var L = game.soldiers.filter(func(s): return s.team == tm); L.sort_custom(func(a, b): return a.score > b.score); if so: L = game.mx.rank()
		var col := BLUE if t == 0 else RED
		c.draw_rect(Rect2(xx, y0, cw, 58), a_(col, 0.35)); c.draw_rect(Rect2(xx, y0, 5, 58), col); T(FB, "RANGLISTE" if so else ("WIR" if t == 0 else "GEGNER"), Vector2(xx + 22, y0 + 42), 38); if two: T(FB, str(int(game.teams[tm])), Vector2(xx + cw - 20, y0 + 44), 46, WHITE, 2)
		c.draw_rect(Rect2(xx, y0 + 58, cw, 34), Color(0.02, 0.03, 0.04, 0.86))
		for h in ([["STUFE" if game.mode == Game.Modes.GG else "ABSCHÜSSE", cw - 320, 2]] if so else []) + [["NAME", 22, 0], ["PUNKTE", cw - 190, 2], ["K", cw - 110, 2], ["T", cw - 40, 2]]: T(FM, h[0], Vector2(xx + h[1], y0 + 82), 20, DIM, h[2], false)
		for i in L.size():
			var s: Soldier = L[i]; var y = y0 + 92 + i * 42; c.draw_rect(Rect2(xx, y, cw, 41), Color(0.05, 0.07, 0.085, 0.84) if not s.is_player else Color(0.36, 0.25, 0.06, 0.88)); var cc := WHITE if s.alive or end else a_(DIM, 0.7)
			if so: T(FS, str(int(game.teams[s.team]) + (1 if game.mode == Game.Modes.GG and int(game.teams[s.team]) < game.limit else 0)), Vector2(xx + cw - 320, y + 30), 26, GOLD, 2, false)
			T(FS, ("%d   " % (i + 1) if so else "") + s.nick, Vector2(xx + 22, y + 30), 26, cc, 0, false); T(FS, str(s.score), Vector2(xx + cw - 190, y + 30), 26, cc, 2, false); T(FS, str(s.kills), Vector2(xx + cw - 110, y + 30), 26, cc, 2, false); T(FS, str(s.deaths), Vector2(xx + cw - 40, y + 30), 26, cc, 2, false)

func _draw_end(S: Vector2) -> void:
	var a := clampf(end.t * 1.6, 0, 1); c.draw_rect(Rect2(Vector2.ZERO, S), Color(0.01, 0.015, 0.02, 0.62 * a)); var col := GOLD if end.win else RED
	var ti := "SIEG" if end.win else "NIEDERLAGE"
	if Game.Modes.solo(game.mode) and not end.win: ti = "PLATZ %d" % (game.mx.rank().find(game.player) + 1)
	if game.cp: ti = "MISSION ERFÜLLT"
	if game.mode == 2: ti = ("NEUER REKORD: WELLE %d" if game.record else "WELLE %d ERREICHT") % game.wave
	T(FB, ti, Vector2(S.x * 0.5, S.y * 0.17), int(128 + (1 - a) * 60), a_(col, a), 1); T(FM, "+%d EP BONUS     %s, STUFE %d" % [end.bonus, Rec.rank().to_upper(), Settings.level()], Vector2(S.x * 0.5, S.y * 0.17 + 48), 30, a_(DIM, a), 1)
	if game.cp: game.cp.draw_end(self, S, end.t); return
	if game.got:
		var ks: Array = game.got.keys(); ks.sort_custom(func(u, v): return Rec.RARE[u] > Rec.RARE[v]); ks = ks.slice(0, 12)
		for i in ks.size(): var mp := Vector2(S.x * 0.5 + (i - (ks.size() - 1) * 0.5) * 62.0, S.y * 0.255); var ma := clampf((end.t - 0.3 - i * 0.08) * 5.0, 0, 1); Rec.badge(c, mp, 23, ks[i], ma); if game.got[ks[i]] > 1: T(FB, "%d" % game.got[ks[i]], mp + Vector2(22, 24), 21, a_(WHITE, ma), 1)
	if end.t > 0.9:
		_board(S, S.y * 0.30); var p = game.player; var x := S.x * 0.5 - 540
		var q := [["TREFFERQUOTE", "%d %%" % roundi(100.0 * p.landed / maxi(p.fired, 1))], ["KOPFSCHÜSSE", str(game.heads)], ["BESTE SERIE", str(game.best_streak)], ["WEITESTER ABSCHUSS", "%d m" % int(game.far)]]
		var y := S.y - 118
		for i in 4: c.draw_rect(Rect2(x + i * 272, y, 264, 84), Color(0.03, 0.045, 0.055, 0.85)); c.draw_rect(Rect2(x + i * 272, y, 264, 3), a_(GOLD, 0.8)); T(FB, q[i][1], Vector2(x + i * 272 + 132, y + 46), 40, WHITE, 1, false); T(FM, q[i][0], Vector2(x + i * 272 + 132, y + 73), 20, DIM, 1, false)

func _draw_map() -> void:
	var p = game.player; var sz := map.size; var m := sz * Vector2(0.5, 0.6); var sc := 0.42
	map.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.03, 0.045, 0.055, 0.62))
	var pos = p.global_position; var x := Transform2D(p.yaw, Vector2(sc, sc), 0, m) * Transform2D(0, -Vector2(400 + pos.x * 10, 480 + pos.z * 10))
	map.draw_set_transform_matrix(x); map.draw_texture(map_vp.get_texture(), Vector2.ZERO, Color(1, 1, 1, 0.9)); map.draw_set_transform_matrix(Transform2D())
	var sweep := fmod(p.now(), 2.2) / 2.2
	# Wenn nur noch zwei Gegner übrig sind, kurze Suchimpulse bis an den Kartenrand.
	var scan: bool = game.sv != null and game.wave_left in [1, 2] and sweep < 0.32
	if game.uav[p.team] > 0 or scan: map.draw_arc(m, sweep * 260, 0, TAU, 48, Color(0.5, 0.85, 1, 0.35 * (1 - sweep)), 3, true)
	for f in game.flags:
		var q := (x * Vector2(400 + f.pos.x * 10, 480 + f.pos.z * 10)).clamp(Vector2(14, 14), sz - Vector2(14, 14)); var fc: Color = WHITE if f.own < 0 else (BLUE if not game.other(f.own) else RED)
		map.draw_circle(q, 11, Color(0, 0, 0, 0.65)); map.draw_string(FB, q + Vector2(-5, 7), f.name, 0, -1, 21, fc)
	if game.sv:
		for s in game.sv.stations: var q := (x * Vector2(400 + s.x * 10, 480 + s.z * 10)).clamp(Vector2(14, 14), sz - Vector2(14, 14)); map.draw_circle(q, 10, Color(0.02, 0.08, 0.04, 0.8)); map.draw_string(FB, q + Vector2(-5, 7), "$", 0, -1, 20, Color(0.55, 1.0, 0.65))
	for tg in game.mx.tags.values():
		var q := x * Vector2(400 + tg.pos.x * 10, 480 + tg.pos.z * 10); if Rect2(Vector2.ZERO, sz).has_point(q): map.draw_circle(q, 5, Color(0, 0, 0, 0.6)); map.draw_arc(q, 5, 0, TAU, 16, GOLD if tg.team != p.team else BLUE, 2, true)
	for s in game.soldiers:
		if s == p or not s.alive: continue
		var q := x * Vector2(400 + s.global_position.x * 10, 480 + s.global_position.z * 10)
		if s.team == p.team:
			q = q.clamp(Vector2(6, 6), sz - Vector2(6, 6)); var d := Vector2(-sin(s.body_yaw), -cos(s.body_yaw)).rotated(p.yaw); _arrow(q, d, 7, BLUE)
		elif scan:
			q = q.clamp(Vector2(9, 9), sz - Vector2(9, 9))
			map.draw_circle(q, 5, RED)
			map.draw_arc(q, 7 + sweep * 26, 0, TAU, 20, a_(RED, 1.0 - sweep * 3), 2)
		elif game.uav[p.team] > 0 or p.now() - s.last_shot < 1.4: map.draw_circle(q, 6.5, Color(0, 0, 0, 0.5)); map.draw_circle(q, 5, RED)
	_arrow(m, Vector2.UP, 10, WHITE)
	map.draw_rect(Rect2(Vector2.ZERO, sz), Color(1, 1, 1, 0.22), false, 2); map.draw_rect(Rect2(0, 0, 60, 3), ICE)
func _arrow(q: Vector2, d: Vector2, r: float, col: Color) -> void:
	var s := d.orthogonal(); map.draw_colored_polygon(PackedVector2Array([q + d * r * 1.35, q + s * r * 0.85 - d * r * 0.8, q - d * r * 0.35, q - s * r * 0.85 - d * r * 0.8]), col)

# ---------------------------------------------------------------- Markierungen
var pins := []          # [Soldier oder null, Ort, Restzeit]
func pin(who: Soldier, at: Vector3) -> void:
	pins = pins.filter(func(q): return q[0] != who or (who == null and q[0] != null)); pins.append([who, at, 7.0 if who else 12.0]); Lib.play2d(game, "ui_click", -4, 1.4 if who else 1.0)
func _pins(p: Player, S: Vector2) -> void:
	var dt := get_process_delta_time()
	for q in pins.duplicate():
		q[2] -= dt
		if q[2] <= 0 or (q[0] and (not is_instance_valid(q[0]) or not q[0].alive)): pins.erase(q); continue
		var at: Vector3 = q[0].global_position + Vector3.UP * 2.15 if q[0] else q[1] + Vector3.UP * 0.3; var sc := _proj(p, at, S)
		if sc == Vector2.INF: continue
		sc = sc.clamp(Vector2(60, 60), S - Vector2(60, 200)); var col: Color = RED if q[0] else GOLD; var al := clampf(q[2], 0, 1) * 0.95
		c.draw_colored_polygon(PackedVector2Array([sc + Vector2(-13, -20), sc + Vector2(13, -20), sc]), a_(col, al)); T(FM, "%d m" % int(at.distance_to(p.global_position)), sc + Vector2(0, -27), 19, a_(WHITE, al), 1)
