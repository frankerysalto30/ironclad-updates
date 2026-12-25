extends Node3D
func _ready():
	var t := Time.get_ticks_msec()
	var w := World.new(); add_child(w); w.build(); print("build ", Time.get_ticks_msec() - t); t = Time.get_ticks_msec()
	if "nav" in OS.get_cmdline_user_args(): w.bake_nav(); print("nav ", Time.get_ticks_msec() - t, " polys ", w.nav.navigation_mesh.get_polygon_count())
	print("sun ", w.sun.global_basis.z)
	var cam := Camera3D.new(); cam.fov = 75; cam.near = 0.03; cam.far = 400; add_child(cam)
	for a in OS.get_cmdline_user_args():
		if not ":" in a: continue
		var p := a.split(":"); var v := p[1].split(","); var r := p[2].split(",")
		cam.position = Vector3(float(v[0]), float(v[1]), float(v[2])); cam.rotation_degrees = Vector3(float(r[1]), float(r[0]), 0)
		cam.projection = Camera3D.PROJECTION_PERSPECTIVE; cam.fov = 75
		if p[0] == "top": cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 100; w.env.volumetric_fog_enabled = false; w.env.fog_enabled = false
		if "gi" in OS.get_cmdline_user_args(): w.env.sdfgi_enabled = true
		if "ssr" in OS.get_cmdline_user_args(): w.env.ssr_enabled = true
		for k in (12 if 'gi' in OS.get_cmdline_user_args() else 5): await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("res://.ausgabe/map_%s.jpg" % p[0], 0.92)
		print(p[0], " ", Time.get_ticks_msec() - t, " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " prims ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)); t = Time.get_ticks_msec()
	get_tree().quit()
