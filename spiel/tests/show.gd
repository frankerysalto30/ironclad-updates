extends Node3D
# Nahaufnahme: Dateien (glb-Pfade oder Namen aus assets/guns) nebeneinander
func _ready():
	var env := Environment.new(); env.background_mode = Environment.BG_SKY; var sk := Sky.new(); var pm := PanoramaSkyMaterial.new(); pm.panorama = load("res://assets/sky/sky.hdr"); sk.sky_material = pm; env.sky = sk; env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.tonemap_exposure = 1.5; env.ssao_enabled = true; env.ssao_radius = 0.05
	var we := WorldEnvironment.new(); we.environment = env; add_child(we); get_viewport().msaa_3d = Viewport.MSAA_4X
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-40, 60, 0); l.light_energy = 2.5; add_child(l)
	var L := OS.get_cmdline_user_args(); var cam := Camera3D.new(); cam.near = 0.01; cam.fov = 26; add_child(cam); var i := 0; var camo := 0; var ang := Vector3(1.0, 0.35, -0.55)
	for f in L:
		if f.begins_with("camo="): camo = int(f.substr(5)); continue
		var g: Node3D
		if f.ends_with(".glb"):
			var d := GLTFDocument.new(); var st := GLTFState.new(); d.append_from_file(f, st); g = d.generate_scene(st)
			for mi: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false):
				for k in mi.mesh.get_surface_count(): mi.set_surface_override_material(k, Lib.gun_material(mi.mesh.surface_get_material(k).resource_name, camo, false))
		else: g = Lib.gun_model(f, camo)
		add_child(g); await get_tree().process_frame
		var bb := AABB(); var first := true
		for mi: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false): var a := mi.global_transform * mi.get_aabb(); bb = a if first else bb.merge(a); first = false
		var c := bb.get_center() + Vector3(0, 0, -bb.size.z * 0.05); cam.position = c + ang.normalized() * bb.size.z * 1.5; cam.look_at(c)
		for k in 3: await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://.ausgabe/show_%02d.png" % i); i += 1; g.queue_free()
	get_tree().quit()
