extends Node3D
var g: Game
var path := PackedVector3Array(); var pi_ := 0; var rep := 0.0
func arg(k: String, d: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(k + "="): return a.split("=")[1]
	return d
func _ready():
	if arg("shots", "") != "": _r(false)
	Settings.actions(); Settings.audio_buses(); seed(int(arg("seed", "3")))
	Lib.preload_all(); Settings.primary = arg("gun", "m4"); Settings.diff = int(arg("diff", "1"))
	var t := Time.get_ticks_msec()
	var w := preload("res://scripts/maps.gd").make(int(arg("map", "0"))); add_child(w); w.build(); w.bake_nav(); print("nav polys ", w.nav.navigation_mesh.get_polygon_count(), " ms ", Time.get_ticks_msec() - t)
	if arg("gi", "0") == "1": w.env.sdfgi_enabled = true; w.env.ssr_enabled = true
	for i in 6: await get_tree().physics_frame
	print("phys ", Time.get_ticks_msec() - t); g = Game.new(); add_child(g); g.start(w, int(arg("mode", "0")), {mu = Array(arg("mu", "").split("-")) if arg("mu", "") else [], rules = {foes = int(arg("foes", "6")), mates = int(arg("mates", "5"))}}); print("started ", Time.get_ticks_msec() - t); g.countdown = 0.3; if arg("lim", "") != "": g.limit = int(arg("lim", ""))
	g.player.auto_drive = {x = true}
	var secs := float(arg("t", "60")); var shots := arg("shots", ""); var el := 0.0; var last := 0; var sn := 0
	var sh := []
	w.quality(int(arg("q", "1")), get_viewport())
	w.set_time(arg("night", "0") == "1")
	var ev := arg("ev", ""); var evs := Array(ev.split(",")) if ev != "" else []; var cd := 0.0
	if evs.size(): shots = "999"; secs = 80
	if shots != "": sh = Array(shots.split(",")).map(func(x): return float(x))
	if sh.size(): _r(false)
	while el < secs:
		var t_a := Time.get_ticks_usec(); var al := g.soldiers.map(func(x): return x.alive); var cu := g.player.cur
		await get_tree().process_frame
		if arg("perf", "") != "":
			var ms := (Time.get_ticks_usec() - t_a) / 1000.0; var why := ""
			for i in al.size(): if al[i] != g.soldiers[i].alive: why += "tot " if al[i] else "spawn "
			if cu != g.player.cur: why += "wechsel "
			perf.append([ms, why, el])
			if el > 4 and int(el * 60) % 200 == 0: g.player._switch(1 - g.player.cur)
		var dt := get_process_delta_time(); el += dt; _drive(dt)
		if Engine.get_process_frames() % 1 == 0 and arg("v", "") != "": print("el ", el, " ms ", Time.get_ticks_msec() - t)
		if arg("streak", "") != "" and el > 3 and el - dt <= 3: g.have[1] = 1; g.player.auto_drive["ks2"] = true
		cd -= dt
		if evs.size() and cd <= 0 and el > float(arg("from","2")) and _ev(evs[0]): evs.pop_front(); sh = [0.0]; cd = 2.5; if evs.size(): sh.append(999.0)
		if sh.size() and el >= sh[0]:
			sh.pop_front(); _r(true)
			for k in int(arg("warm", "3")):
				var tt := Time.get_ticks_msec(); await RenderingServer.frame_post_draw; print("frame ms ", Time.get_ticks_msec() - tt)
			await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("res://.ausgabe/battle_%s%d.jpg" % [arg("tag", ""), sn], 0.93); sn += 1
			if arg("bots", "0") != "0": await _bots(sn, int(arg("bots", "0")))
			print("shot ", sn, " t=", el, " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)); _r(false)
		if sh.size() == 0 and shots != "": break
		if int(el / 10) != last:
			last = int(el / 10); print("t=%d teams=%s kills=%s deaths player k%d d%d mag%d pos=%s fps=%d nodes=%d" % [el, g.teams, g.soldiers.map(func(s): return s.kills), g.player.kills, g.player.deaths, g.player.gun().mag, g.player.global_position.round(), Engine.get_frames_per_second(), get_tree().get_node_count()])
	if perf.size():
		perf = perf.slice(60); perf.sort_custom(func(a, b): return a[0] > b[0]); print("PERF median %.2f p99 %.2f" % [perf[perf.size() / 2][0], perf[perf.size() / 100][0]]); for i in 14: print("   ", perf[i])
	for b in g.bots: print(b.nick, " k", b.kills, " d", b.deaths, " pos ", b.global_position.round(), " alive ", b.alive)
	get_tree().quit()
func _drive(dt: float) -> void:
	var p := g.player; var a := p.auto_drive
	if not p.alive: return
	var best: Soldier = null; var bd := 60.0
	for s in g.soldiers:
		if s.team != p.team and s.alive:
			var d := s.global_position.distance_to(p.global_position)
			if d < bd and g.los(p.cam.global_position, s.chest()): best = s; bd = d
	a.left = false; a.right = false; a.fire = false; a.ads = false; a.fwd = false; a.sprint = false
	var want := Vector3.ZERO
	if best:
		want = best.chest() - p.cam.global_position; a.ads = bd > 8
		if arg("human", "0") == "1":
			# mittelmäßiger Mensch: Reaktionszeit, zittriges Zielen, folgt Bewegungen mit Verzug
			if best != hum: hum = best; hum_t = 0.0
			hum_t += dt; var tt := g.player.now(); want = best.chest() - best.velocity * 0.12 - p.cam.global_position
			want += (p.cam.global_basis.x * (sin(tt * 2.3) + sin(tt * 5.1) * 0.5) + Vector3.UP * (sin(tt * 1.9 + 1.0) + sin(tt * 4.3) * 0.4)) * bd * 0.013
			a.left = fmod(tt, 1.8) < 0.7; a.right = fmod(tt, 1.8) > 1.1
			if hum_t < 0.32: return
		var f := -p.cam.global_basis.z; a.fire = f.angle_to(want) < 0.05 and (Engine.get_process_frames() % 40 < 26)
	else:
		rep -= dt
		if rep < 0 or pi_ >= path.size():
			rep = 3.0; var e: Soldier = null; var ed := 1e9
			for s in g.soldiers:
				if s.team != p.team and s.alive and s.global_position.distance_to(p.global_position) < ed: e = s; ed = s.global_position.distance_to(p.global_position)
			if e: path = NavigationServer3D.map_get_path(get_world_3d().navigation_map, p.global_position, e.global_position, true); pi_ = 1
		if pi_ < path.size():
			var v := path[pi_] - p.global_position; v.y = 0
			if v.length() < 0.6: pi_ += 1
			else: want = v; a.fwd = true; a.sprint = true
	if want != Vector3.ZERO:
		p.yaw = lerp_angle(p.yaw, atan2(-want.x, -want.z), 1 - exp(-dt * 9)); p.pitch = lerpf(p.pitch, atan2(want.y, Vector2(want.x, want.z).length()), 1 - exp(-dt * 9))

func _r(on: bool) -> void:
	get_viewport().disable_3d = not on
	RenderingServer.render_loop_enabled = on

func _bots(sn: int, n: int) -> void:
	var c := Camera3D.new(); c.fov = 50; add_child(c); c.current = true; g.hud.visible = false; var i := 0
	var L := g.bots.filter(func(b): return b.alive == (arg("corpse", "0") == "0") and (b.alive or b.sim.active) and b.team == int(arg("bt", "1"))); L.sort_custom(func(a, b): return a.last_shot > b.last_shot)
	for b in L:
		if i >= n: break
		var f: Vector3 = b.aim_dir if b.alive else Vector3.FORWARD; f.y = 0; f = f.normalized(); var o := Vector3.INF
		var at: Vector3 = b.global_position + Vector3.UP * (1.05 if b.alive else 0.3)
		for d in [f.rotated(Vector3.UP, -0.7), f.rotated(Vector3.UP, 0.8), f.rotated(Vector3.UP, 1.6), f.rotated(Vector3.UP, -1.6)]:
			if o == Vector3.INF and g.los(at, at + d * 2.7 + Vector3.UP * 0.5): o = at + d * 2.5 + Vector3.UP * 0.35
		if o == Vector3.INF: continue
		c.global_position = o; c.look_at(at); await RenderingServer.frame_post_draw; await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("res://.ausgabe/bot_%s%d_%d.jpg" % [arg("tag", ""), sn, i], 0.93); print("bot ", b.nick, " alive ", b.alive, " anim ", b.cur_anim, " wid ", b.wid); i += 1
	c.queue_free(); g.player.cam.current = true; g.hud.visible = true

func _ev(e: String) -> bool:
	var p := g.player; var near := 99.0
	for s in g.soldiers:
		if s.team != p.team and s.alive and g.los(p.cam.global_position, s.chest()): near = minf(near, s.global_position.distance_to(p.global_position))
	match e:
		"ads": return p.alive and p.ads > 0.95 and p.now() - p.last_shot < 0.05 and near < 40
		"fire": return p.alive and p.ads < 0.05 and p.now() - p.last_shot < 0.05
		"hit": return g.hud.hit_t > 0.15
		"wait": return true
		"corpse": return g.bots.any(func(b): return not b.alive and b.sim.active and b.dead_t > 1.2)
		"xpl":
			if _x == 0: g.explode(p.cam.global_position - p.cam.global_basis.z * Vector3(9, 0, 9) - Vector3(0, 1.4, 0), 6, 120, p, "Test"); _x = 5
			_x -= 1; return _x == 1
		"boom": return g.soldiers.size() > 0 and g.have[1] == 0 and p.auto_drive.has("ks2") and Engine.get_process_frames() > 0 and p.shake > 0.5
		"dead": return not p.alive and g.respawn.get(p, 0) < 2.8 and g.respawn.get(p, 0) > 0
		"near": return p.alive and near < 14
	return false

var _x := 0
var hum: Soldier
var hum_t := 0.0
var perf := []
