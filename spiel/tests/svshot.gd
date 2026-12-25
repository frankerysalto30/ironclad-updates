extends "res://tests/battle.gd"
func snap(n: String) -> void:
	_r(true); for i in 4: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("res://.ausgabe/sv_%s.jpg" % n, 0.92); _r(false); print("shot ", n)
func _ready():
	Settings.actions(); Settings.audio_buses(); seed(5); _r(false); Settings.quality = 1; Settings.scale = 1.0
	var m: Node = load("res://scripts/main.gd").new(); m.auto_q = false; add_child(m)
	while m.page == null: await get_tree().process_frame
	m._start({mode = 2}); while m.game == null: await get_tree().process_frame
	g = m.game; g.countdown = 0.05; var p := g.player; p.auto_drive = {x = true}
	for i in 10: await get_tree().process_frame
	p.money = 7350; var only := arg("only", "")
	p.global_position = Vector3(1.5, 0.1, 32.6); p.yaw = 0.0; g.have = [1, 1, 0, 1, 1]
	if only in ["", "a"]:
		for b in g.bots: b.set_physics_process(false)
		for i in 20: await get_tree().process_frame
		await snap("station"); p.global_position = Vector3(1.5, 0.1, 30.8); for i in 5: await get_tree().process_frame
		for t in 3: m.shop_tab = t; m._pause("shop"); for i in 3: await get_tree().process_frame
		m.shop_tab = 0; m._open("shop"); await get_tree().process_frame; await snap("shop0"); m.shop_tab = 2; m._open("shop"); await get_tree().process_frame; await snap("shop2"); m._resume()
	if only in ["", "b"]:
		g.wave = 5; g.wave_left = 9; g.to_spawn = 0; g.frozen = true; p.global_position = Vector3(1.5, 0.1, 37.0); p.vm.visible = false; var k := 0
		for b in g.bots:
			if b.team == 1 and k < 7: b.mark(k, 500); b.spawn(Vector3(-2.7 + k * 1.4, 0.1, 32.4), PI); b.set_physics_process(false); b.aim_dir = Vector3(0, 0, 1); k += 1
			elif not b.alive and b.team == 0 and k == 0: b.mark(8, 420); b.spawn(Vector3(-4.2, 0.1, 32.8), PI); b.set_physics_process(false); b.aim_dir = Vector3(0, 0, 1); k = 0; b.nick = "Panzertrupp"
		var c := Camera3D.new(); c.fov = 42; add_child(c); c.global_position = Vector3(0.9, 1.5, 38.6); c.look_at(Vector3(0.9, 0.95, 32.4)); c.current = true; g.hud.visible = false
		for i in 12: await get_tree().process_frame
		for b in g.bots: b.blink()
		c.current = true; var l := OmniLight3D.new(); l.light_energy = 5; l.omni_range = 9; add_child(l); var kk := 0
		for b in g.bots:
			if not b.alive or not str(b.kind) in arg("k", "6").split("-") or kk & (1 << b.kind): continue
			kk |= 1 << b.kind
			c.global_position = b.global_position + Vector3(-0.8, 1.3, 2.3); c.look_at(b.global_position + Vector3.UP * 1.0); l.global_position = c.global_position + Vector3(0.6, 0.8, 0.4); b.blink(); await get_tree().process_frame; await snap("art%d" % b.kind)
		g.hud.visible = true; c.current = false; p.cam.current = true
	if only in ["", "c"]:
		g.sv.unit(1, "turret", p.nid, Vector3(2.6, 0, 30.5), 0.4); g.sv.unit(2, "heli", p.nid, Vector3.ZERO, 0.9); g.sv.units[1].t = 30.0; g.frozen = true
		var c := Camera3D.new(); c.fov = 45; add_child(c); c.global_position = Vector3(4.0, 1.5, 32.0); c.look_at(Vector3(2.6, 0.75, 30.5)); c.current = true
		for i in 4: await get_tree().process_frame
		await snap("turm"); g.sv.units[1].n.set_process(false); c.global_position = g.sv.units[1].n.global_position + Vector3(9, -5, 9); c.look_at(g.sv.units[1].n.global_position); await snap("heli")
	get_tree().quit()
