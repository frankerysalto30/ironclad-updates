extends "res://tests/battle.gd"
func _ready():
	var tr := get_tree(); Settings.actions(); Settings.audio_buses(); seed(4); Lib.preload_all(); Settings.diff = 1
	var w := preload("res://scripts/maps.gd").make(int(arg("map", "0"))); add_child(w); w.build(); w.bake_nav()
	for i in 4: await tr.physics_frame
	g = Game.new(); g.map_i = int(arg("map", "0")); add_child(g); g.start(w, 0); g.countdown = 0.1; var p := g.player; p.auto_drive = {x = true}
	for i in 20: await tr.physics_frame
	for b in g.bots: b.set_physics_process(false); b.global_position = g.nav_point(Vector3(20 if b.team == 1 else -30, 0, -30)); b.spawn_t = 9999
	p.spawn_t = 9999
	var W := func(n): for i in n: await tr.physics_frame
	# Enterhaken auf verschiedene Punkte
	Settings.special = 0; var hi := 0.0
	for k in 40:
		p.hp = 100; p.hook = Vector3.INF; p.global_position = g.nav_point(Vector3(randf_range(-30, 30), 0.1, randf_range(-38, 38))); p.reset_physics_interpolation(); p.velocity = Vector3.ZERO; await W.call(4)
		p.yaw = randf() * TAU; p.pitch = randf_range(0.0, 0.9); await W.call(3); g.sx.cur = 0; g.sx.charge = 1.0; var y0 := p.global_position.y; g.sx.use(); var on: bool = p.hook != Vector3.INF; await W.call(150)
		hi = maxf(hi, p.global_position.y); if absf(p.global_position.x) > 38 or absf(p.global_position.z) > 46 or p.global_position.y < -0.5: print("AUSSERHALB ", p.global_position)
		if k < 6: print("Haken ", on, " von ", snappedf(y0, 0.1), " auf ", p.global_position.snappedf(0.1), " hängt ", p.hook != Vector3.INF, " LP ", p.hp)
	var okk := 0; var tries := 0
	for k in 60:
		var a := g.nav_point(Vector3(randf_range(-30, 30), 0.1, randf_range(-38, 38))); var yw := randf() * TAU; var o := a + Vector3.UP * 1.6; var fw := Basis(Vector3.UP, yw) * Vector3.FORWARD; var r := g.ray(o, o + fw * 20, 1)
		if r.is_empty() or absf(r.normal.y) > 0.2: continue
		var top := g.ray(r.position + fw * 0.4 + Vector3.UP * 8, r.position + fw * 0.4, 1)
		if top.is_empty() or top.position.y > 7.5 or top.position.y < 2.0 or absf(r.position.x) > 33 or absf(r.position.z) > 45: continue
		var aim: Vector3 = r.position; aim.y = top.position.y - 0.35; p.global_position = a; p.reset_physics_interpolation(); p.velocity = Vector3.ZERO; await W.call(4); var v := (aim - o); p.yaw = atan2(-v.x, -v.z); p.pitch = atan2(v.y, Vector2(v.x, v.z).length()); await W.call(3); g.sx.charge = 1; g.sx.use(); if p.hook == Vector3.INF: continue
		tries += 1; await W.call(170); if p.global_position.y > top.position.y - 0.3: okk += 1
		else: print("   verfehlt: Kante ", snappedf(top.position.y, 0.1), " Normale ", snappedf(top.normal.y, 0.01), " gefunden ", p.ledge.snappedf(0.1), " Spieler ", p.global_position.snappedf(0.1), " Treffer ", r.position.snappedf(0.1))
	print("Dächer ", okk, " von ", tries); print("höchster Punkt ", snappedf(hi, 0.1)); p.global_position = g.nav_point(Vector3(0, 0, 40)); await W.call(20)
	Settings.special = 1; g.sx.cur = 1; g.sx.charge = 1.0; g.sx.use(); var mx := 0.0; for i in 70: await tr.physics_frame; mx = maxf(mx, p.global_position.y)
	print("Schub Höhe ", snappedf(mx, 0.1), " LP ", p.hp)
	p.hp = 20; Settings.special = 2; g.sx.cur = 2; g.sx.charge = 1.0; g.sx.use(); print("Stim LP ", p.hp, " Tempo ", g.sx.rush)
	var E := g.bots.filter(func(b): return b.team == 1); E[0].global_position = p.global_position + Vector3(0, 0, -5); E[0].set_physics_process(true); await W.call(3)
	Settings.special = 3; g.sx.cur = 3; g.sx.charge = 1.0; g.sx.use(); print("Sensor ", g.hud.pins.size())
	Settings.special = 4; g.sx.cur = 4; g.sx.charge = 1.0; g.sx.use(); print("Schock ", E[0].stun_t); await W.call(60); print("steht ", E[0].velocity.length() < 0.6)
	Settings.special = 5; g.sx.cur = 5; g.sx.charge = 1.0; g.sx.use(); E[1].set_physics_process(true); E[1].global_position = g.nav_point(p.global_position + Vector3(8, 0, -30)); await W.call(240); print("Lockvogel ", g.sx.decoys.size(), " Ziel nahe ", E[1].last_known.distance_to(g.sx.decoys[0][0].global_position) if g.sx.decoys else -1)
	p.gun().mag = 0; p.gun().res = 0; p.frags = 0; Settings.special = 6; g.sx.cur = 6; g.sx.charge = 1.0; g.sx.use(); print("Nachschub ", p.gun().mag, "/", p.gun().res, " ", p.frags)
	g.sx.use(); print("lädt: ", g.hud.note_s); p.auto_drive["special"] = true; p.spawn_t = 9999; g.sx.charge = 1.0; Settings.special = 1; g.sx.cur = 1; await W.call(4); print("Taste ", g.sx.charge < 0.5); tr.quit()
