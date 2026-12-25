extends Node
## Wiederholung des letzten Abschusses: zeichnet Haltungen und Schüsse auf und spielt sie aus Sicht des Schützen ab.

signal done
const STEP := 1.0 / 30.0
const PRE := 4.2          # Sekunden vor dem Abschuss
const POST := 0.9         # Sekunden danach
var g: Game
var on := false
var frames := []          # [Zeit, {nid: [Ort, Tempo, Blick, Merker, Waffe, Zielen, Auge]}]
var events := []          # [Zeit, Art, ...]
var clip := {}            # letzter Abschuss: k, v, t, weapon, head, frames, events
var acc := 0.0
# Wiedergabe
var t := 0.0
var fi := 0
var ei := 0
var k: Soldier
var v: Soldier
var body: Bot             # Stellvertreter für die eigene Figur
var ads := 0.0
var hit := 9.0
var kvm := ""
var rl := false
var fov := 60.0
var look_o := Vector3.ZERO
var shake := 0.0

func now() -> float: return Soldier.clock

func _row(s: Soldier) -> Array:
	return [s.global_position, s.velocity, s.look(), s.net_flags(), s.wid_now(), s.ads if s is Player else -1.0, s.eye()]

func _process(dt: float) -> void:
	if on: _play(dt / maxf(Engine.time_scale, 0.01)); return
	if g.mode in [2, 8] or g.paused or g.waiting: return
	acc += dt
	if acc < STEP: return
	acc = fmod(acc, STEP); var f := {}
	for s in g.soldiers: if s.alive: f[s.nid] = _row(s)
	var q := [now(), f]; frames.append(q)
	if clip and now() < clip.t + POST: clip.frames.append(q)
	while frames.size() and frames[0][0] < now() - PRE - 0.3: frames.pop_front()
	while events.size() and events[0][0] < now() - PRE - 0.3: events.pop_front()

func _ev(e: Array) -> void:
	if on or g.mode in [2, 8]: return
	events.append(e)
	if clip and now() < clip.t + POST: clip.events.append(e)
func shot(s: Soldier, e: Vector3, quiet: bool) -> void: _ev([now(), "shot", s.nid, e, quiet])
func boom(p: Vector3, r: float, big: float) -> void: _ev([now(), "boom", p, r, big])
func died(q: Soldier, by: Soldier, weapon: String, head: bool) -> void:
	_ev([now(), "died", q.nid, q.hit_dir, q.hit_dmg, q.hit_pos])
	if on or g.mode in [2, 8] or by == null or by == q or by.team == q.team: return
	clip = {k = by.nid, v = q.nid, t = now(), weapon = weapon, head = head, frames = frames.duplicate(), events = events.duplicate(), own = by == g.player, camo = by.gun().camo if by is Player else (by as Bot).gcamo, att = by.gun().att if by is Player else Weapons.NONE}

func ready_() -> bool: return clip.size() > 0 and clip.frames.size() > 30 and g.by_id.has(clip.k) and g.by_id.has(clip.v)

func play() -> void:
	k = g.by_id[clip.k]; v = g.by_id[clip.v]; on = true; fi = 0; ei = 0; t = clip.frames[0][0]; hit = 9.0; kvm = ""; ads = 0.0
	var p := g.player; p.set_process(false); p.set_physics_process(false); p.lamp.visible = false; p.dot.visible = false; g.hud.scope(0)
	g.hud.dmg_dirs.clear(); g.hud.pops.clear(); g.hud.nums.clear()
	if k != p:
		body = Bot.new(); add_child(body); body.setup(g, p.team, p.nick, Settings.skin, [Settings.skin, Settings.suit, Settings.camo]); body.nid = p.nid; body.alive = false; body.model.visible = false
	var f: Dictionary = clip.frames[0][1]
	for b in _cast(): _set_alive(b, f.get(b.nid, []))
	p.alive = false; p.vm.visible = true

func _cast() -> Array:
	var r: Array = g.bots.duplicate()
	if body: r.append(body)
	return r

func _set_alive(b: Bot, r: Array) -> void:
	if r.is_empty():
		b.alive = false; b.model.visible = false; b.tag.visible = false
		if b.gun: b.gun.visible = false
		b.sim.physical_bones_stop_simulation(); b.sim.active = false; b.dead_t = 99.0; return
	b.spawn(r[0], atan2(-r[2].x, -r[2].z), r[4]); b.aim_dir = r[2]
	if b == k: b.model.visible = false; b.gun.visible = false; for m in b.gun.find_children("*", "Node3D", true, false): m.visible = false

func skip() -> void: _stop()
func _exit_tree() -> void: Engine.time_scale = 1.0

func _stop() -> void:
	if not on: return
	Engine.time_scale = 1.0; on = false; clip = {}; g.player.vm.visible = false; g.hud.scope(0); done.emit()

func _input(e: InputEvent) -> void:
	if on and t > clip.frames[0][0] + 0.4 and (e.is_action_pressed("use") or e.is_action_pressed("jump")): skip()

func _play(dt: float) -> void:
	dt = minf(dt, 0.05); var fr: Array = clip.frames; var kt: float = clip.t
	Engine.time_scale = 0.3 if t > kt - 0.22 and t < kt + 0.30 else 1.0
	dt *= Engine.time_scale; t += dt; hit += dt
	while fi + 2 < fr.size() and fr[fi + 1][0] <= t: fi += 1
	if t >= fr[fr.size() - 1][0] or fi + 1 >= fr.size(): _stop(); return
	var a: Dictionary = fr[fi][1]; var b: Dictionary = fr[fi + 1][1]; var u := clampf((t - fr[fi][0]) / maxf(fr[fi + 1][0] - fr[fi][0], 0.001), 0, 1)
	for s: Bot in _cast():
		if not a.has(s.nid): continue
		var x: Array = a[s.nid]; var y: Array = b.get(s.nid, x)
		if not s.alive:
			if s.dead_t < 1.0 or not b.has(s.nid): continue
			_set_alive(s, x)
		if x[0].distance_to(y[0]) > 3.0: y = x
		if x[4] != s.wid and s != k: s.equip(x[4])
		s.global_position = x[0].lerp(y[0], u); s.reset_physics_interpolation(); s.velocity = x[1].lerp(y[1], u); s.aim_dir = x[2].lerp(y[2], u).normalized()
		s.crouch = x[3] & 2 != 0; s.visible_now = x[3] & 8 != 0; s.lost_t = 0.0 if s.visible_now else 99.0; s.reload_a = move_toward(s.reload_a, 1.0 if x[3] & 4 else 0.0, dt * 4.0)
	_view(a, b, u, dt)
	while ei < clip.events.size() and clip.events[ei][0] <= t: _event(clip.events[ei]); ei += 1

func _view(a: Dictionary, b: Dictionary, u: float, dt: float) -> void:
	if not a.has(k.nid): return
	var p := g.player; var vm := p.vm; var x: Array = a[k.nid]; var y: Array = b.get(k.nid, x)
	if x[4] != kvm: kvm = x[4]; vm.setup(kvm, clip.camo, clip.att if kvm == k.wid_now() else Weapons.NONE); vm.visible = true
	var w: Dictionary = Weapons.eff(kvm, clip.att if kvm == k.wid_now() else Weapons.NONE); var d: Vector3 = x[2].lerp(y[2], u).normalized(); var vel: Vector3 = x[1].lerp(y[1], u)
	var want := lerpf(x[5], y[5], u) if x[5] >= 0.0 else (1.0 if x[3] & 8 and not x[3] & 4 and Vector2(vel.x, vel.z).length() < 4.0 else 0.0)
	ads = want if x[5] >= 0.0 else move_toward(ads, want, dt / float(w.ads))
	var e: Vector3 = x[6].lerp(y[6], u); var head := p.head; shake = move_toward(shake, 0.0, dt * 3.0)
	head.global_position = e if head.global_position.distance_to(e) > 2.0 or x[5] >= 0.0 else head.global_position.lerp(e, 1.0 - exp(-dt * 22.0))
	var bs := Basis.looking_at(d if absf(d.y) < 0.999 else Vector3.FORWARD); head.global_basis = bs * Basis.from_euler(Vector3(sin(t * 71.0) * 0.006, cos(t * 83.0) * 0.006, 0) * shake)
	var am := smoothstep(0, 1, ads); var base := Settings.vfov(); var zf := rad_to_deg(2.0 * atan(tan(deg_to_rad(base) * 0.5) / float(w.zoom)))
	p.cam.fov = lerpf(base, zf, am if not w.has("scope") else smoothstep(0.72, 1.0, ads))
	vm.visible = not (w.has("scope") and ads > 0.9); g.hud.scope((ads - 0.88) / 0.12 if w.has("scope") else 0.0)
	var mv := Vector2(vel.x, vel.z).length()
	if x[3] & 4 and not rl: vm.reload(w.reload, false)
	rl = x[3] & 4 != 0
	var l: Vector3 = bs.inverse() * (d - look_o) if look_o != Vector3.ZERO else Vector3.ZERO; look_o = d
	vm.update(dt, {look = Vector2(l.x, -l.y) * 500.0, ads = ads, sprint = 1.0 if not x[3] & 8 and mv > 4.2 else 0.0, crouch = 1.0 if x[3] & 2 else 0.0, slide = 0.0, speed = mv, ground = absf(vel.y) < 1.5, strafe = clampf(vel.dot(bs.x) / 5.0, -1, 1), vel = bs.inverse() * vel, stow = 0.0, trigger = false, empty = false})

func _event(e: Array) -> void:
	match e[1]:
		"shot":
			var s: Bot = null
			for q: Bot in _cast(): if q.nid == e[2]: s = q
			var w: Dictionary = Weapons.LIST[kvm if e[2] == k.nid else (s.wid if s else "m4")]; var mz := Vector3.ZERO
			if e[2] == k.nid:
				mz = g.player.vm.muzzle_world(g.player.cam); g.player.vm.fire(ads); shake = 1.0
				Lib.play2d(g, "fire_%s_%d" % [w.snd, randi() % 3], -4.0, 1.25 if e[4] else 1.0, "Quiet" if e[4] else "Guns")
			elif s and s.alive: mz = s.gun.global_transform * s.muzzle; s.shot_fx(mz, e[4])
			else: return
			g.fx.tracer(mz, e[3])
		"boom": g._boom(e[2], e[3], e[4])
		"died":
			for q: Bot in _cast():
				if q.nid == e[2] and q.alive:
					g.fx.impact("flesh", e[5], -e[3]); q._die(e[3], e[4], e[5])
			if e[2] == clip.v: hit = 0.0; Lib.play2d(g, "headshot" if clip.head else "kill", -3)

func draw(h: HUD, S: Vector2) -> void:
	var c := h.c; var m := S * 0.5; var hh := 118.0
	c.draw_rect(Rect2(0, 0, S.x, hh), Color(0, 0, 0, 0.86)); c.draw_rect(Rect2(0, S.y - hh, S.x, hh), Color(0, 0, 0, 0.86)); c.draw_rect(Rect2(0, hh, S.x, 3), HUD.GOLD); c.draw_rect(Rect2(0, S.y - hh - 3, S.x, 3), HUD.GOLD)
	h.T(HUD.FB, "LETZTER ABSCHUSS", Vector2(m.x, 80), 66, HUD.WHITE, 1)
	var mine: bool = k.team == g.player.team; h.T(HUD.FB, k.nick.to_upper() if k != g.player else "DU", Vector2(m.x - 150, S.y - 42), 46, HUD.BLUE if mine else HUD.RED, 2)
	h.icon(clip.weapon, Rect2(m.x - 96, S.y - 92, 192, 64)); h.T(HUD.FB, v.nick.to_upper() if v != g.player else "DU", Vector2(m.x + 150, S.y - 42), 46, HUD.RED if mine else HUD.BLUE, 0)
	h.T(HUD.FM, Settings.key("use") + "   ÜBERSPRINGEN", Vector2(S.x - 40, S.y - 48), 22, HUD.DIM, 2)
	if ads < 0.5: c.draw_circle(m, 2.0, HUD.WHITE)
	if hit < 0.6:
		var q := 12.0 + hit * 14.0; var col := h.a_(HUD.RED, 1.0 - hit / 0.6)
		for d in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]: c.draw_line(m + d * q, m + d * (q + 14.0), col, 4.0, true)
