extends Node3D
func _ready():
	var env := Environment.new(); env.background_mode = Environment.BG_SKY
	var sk := Sky.new(); var pm := PanoramaSkyMaterial.new(); pm.panorama = load("res://assets/sky/sky.hdr"); sk.sky_material = pm; env.sky = sk
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-40, 60, 0); l.light_energy = 2.5; add_child(l)
	var cam := Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 1.55; cam.position = Vector3(3, 0, 0); cam.rotation_degrees = Vector3(0, 90, 0); add_child(cam)
	var names := ["Rifle_Assault","Rifle_Battle","SMG_Full","SMG_Compact","Shotgun_Pump","Shotgun_Auto","Sniper_Rifle","Sniper_Material","Pistol_Full","Pistol_Compact"]
	var i := 0
	for s in ["West","East"]:
		for n in names:
			var g := Lib.gun_model(n + "_" + s, 0); add_child(g)
			g.position = Vector3(0, 0.6 - (i % 7) * 0.21, -0.92 + (i / 7) * 0.92); g.rotation_degrees.x = 0
			var lb := Label3D.new(); lb.text = n+"_"+s; lb.pixel_size = 0.001; lb.rotation_degrees.y = 90; lb.position = g.position + Vector3(0.1,-0.10,0); lb.font_size = 24; add_child(lb)
			i += 1
	for k in 12: await get_tree().process_frame
	await get_tree().create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("res://.ausgabe/guns.jpg", 0.92)
	get_tree().quit()
