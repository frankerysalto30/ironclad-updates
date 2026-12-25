extends "res://tests/battle.gd"
# Wetter- und Stilbilder: map= mu= look=0-2 sun=1 q=
func _ready():
	_r(false); Settings.actions(); Settings.audio_buses(); seed(3); Lib.preload_all(); Settings.quality = int(arg("q", "1")); Settings.scale = 1.0; var mp := int(arg("map", "0"))
	var w := preload("res://scripts/maps.gd").make(mp); add_child(w); w.build(); w.bake_nav(); for i in 5: await get_tree().physics_frame
	w.quality(Settings.quality, get_viewport()); w.set_time(arg("night", "0") == "1"); g = Game.new(); g.map_i = mp; add_child(g); g.start(w, 0, {mu = Array(arg("mu", "").split("-", false))}); g.countdown = 0.05
	var p := g.player; p.auto_drive = {x = true}; for i in 6: await get_tree().process_frame
	g.frozen = true; var V: Array = w.views[int(arg("v", "0"))]; var a: Vector3 = V[0]; var d: Vector3 = V[1] - a
	if arg("sun", "") != "":
		d = w.sun.global_basis.z; var sp := get_world_3d().direct_space_state
		for i in 400: a = g.nav_point(Vector3(randf_range(-28, 28), 0.1, randf_range(-36, 36))) + Vector3.UP * 1.6; if sp.intersect_ray(PhysicsRayQueryParameters3D.create(a, a + d * 200.0, 1)).is_empty(): break
	p.global_position = a - Vector3.UP * 1.6; p.yaw = atan2(-d.x, -d.z) + float(arg("dy", "0")); p.pitch = atan2(d.y, Vector2(d.x, d.z).length()) + float(arg("dp", "0")); for b in g.bots: b.set_physics_process(false)
	for i in 30: await get_tree().process_frame
	if arg("bolt", "") != "": g.mt.storm.bolt = 0.0
	_r(true); for i in int(arg("f", "6")): await RenderingServer.frame_post_draw
	for s in arg("look", "0").split("-"):
		Settings.look = int(s); g.hud.apply(); for i in 2: await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("res://.ausgabe/wx_%s%s.jpg" % [arg("tag", "a"), s], 0.92); print("shot ", s)
	get_tree().quit()
