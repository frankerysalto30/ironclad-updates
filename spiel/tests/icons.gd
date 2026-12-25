extends Node3D
func _ready():
	var sv := SubViewport.new(); sv.size = Vector2i(1152, 384); sv.transparent_bg = true; sv.own_world_3d = true; sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(sv)
	var cam := Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 0.42; cam.position = Vector3(3, 0, 0); cam.rotation_degrees = Vector3(0, 90, 0); sv.add_child(cam)
	var m := StandardMaterial3D.new(); m.shading_mode = 0; m.albedo_color = Color.WHITE
	for id in Weapons.LIST:
		var w: Dictionary = Weapons.LIST[id]; var g := Lib.gun_model(w.file, 0); sv.add_child(g)
		if w.optic != "":
			var top = Lib.part(g, "Attach_Scope"); var o := Lib.gun_model(w.optic, 0); g.add_child(o)
			if top: o.position = top.position
		var lo := Vector3.ONE * 9; var hi := -lo
		for mi in g.find_children("*", "MeshInstance3D", true, false):
			for s in mi.mesh.get_surface_count(): mi.set_surface_override_material(s, m)
			mi.material_override = m; var ab: AABB = (g.global_transform.affine_inverse() * mi.global_transform) * mi.get_aabb(); lo = lo.min(ab.position); hi = hi.max(ab.end)
		g.position = -(lo + hi) * 0.5; cam.size = maxf((hi.z - lo.z) / 3.0, hi.y - lo.y) * 1.04
		await get_tree().process_frame; await get_tree().process_frame; await RenderingServer.frame_post_draw
		var im := sv.get_texture().get_image(); im.convert(Image.FORMAT_RGBA8); im.resize(384, 128, Image.INTERPOLATE_LANCZOS); im.save_png("res://assets/icons/%s.png" % id); g.free()
	get_tree().quit()
