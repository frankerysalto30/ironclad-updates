extends Node3D
# Bilder der Anzeige in den Modi: Marken, Rangliste, Waffenspiel
func pic(n: String) -> void:
	get_viewport().disable_3d = false; RenderingServer.render_loop_enabled = true
	for i in 3: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("res://.ausgabe/ms_%s.jpg" % n); RenderingServer.render_loop_enabled = false; get_viewport().disable_3d = true
func _ready():
	RenderingServer.render_loop_enabled = false; Settings.actions(); Settings.audio_buses(); Lib.preload_all()
	var w := World.new(); add_child(w); w.build(); w.bake_nav(); w.quality(0, get_viewport()); w.set_time(false)
	for i in 6: await get_tree().physics_frame
	for m in [5, 7, 4]:
		var g := Game.new(); add_child(g); g.start(w, m); g.countdown = 0.1; g.player.auto_drive = {x = true}
		for i in 12: await get_tree().physics_frame
		var p := g.player
		for b in g.bots: b.set_physics_process(false)
		if m == 5:
			for i in 2: var v: Soldier = g.bots[i * 7]; v.global_position = p.global_position - p.global_basis.z.rotated(Vector3.UP, p.yaw) * 2.6 + p.cam.global_basis.x * (i * 1.1 - 0.5); g.mx._drop(90 + i, v); g.mx.tags[90 + i].t = 25.0
			g.mx.set_process(false); g.master = false
		else:
			g.teams = [3.0, 5.0, 2.0, 4.0, 1.0, 0.0, 3.0, 7.0]
			for s in g.soldiers: s.kills = int(g.teams[s.team]); s.score = s.kills * 100
		for i in 30: await get_tree().physics_frame
		await pic("m%d" % m)
		if m == 4: g._end_team(7); for i in 80: await get_tree().process_frame
		if m == 4: await pic("end")
		g.queue_free(); await get_tree().process_frame
	get_tree().quit()
