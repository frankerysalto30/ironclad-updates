extends Node3D
# Effekte vor einer Wand zu festen Zeiten
func _ready():
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.45, 0.52, 0.6); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.7, 0.75, 0.8); e.ambient_light_energy = 0.7; e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.glow_enabled = true
	var we := WorldEnvironment.new(); we.environment = e; add_child(we); var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-40, 40, 0); add_child(s)
	for q in [[Vector3(14, 6, 0.2), Vector3(0, 2, -4)], [Vector3(30, 0.2, 30), Vector3(0, 0, 0)]]:
		var b := MeshInstance3D.new(); var m := BoxMesh.new(); m.size = q[0]; b.mesh = m; b.position = q[1]; var sm := StandardMaterial3D.new(); sm.albedo_color = Color(0.4, 0.39, 0.37); b.material_override = sm; add_child(b)
	var c := Camera3D.new(); c.position = Vector3(0, 1.6, 0); c.fov = 60; add_child(c); var fx := FX.new(); add_child(fx); await get_tree().process_frame
	for i in 40: await RenderingServer.frame_post_draw
	var K := ["kfunk", "konf", "kasche", "kblitz", "kgold", "kseele"]
	for i in 6: fx.flourish(K[i], Vector3(-2.5 + i, 1.2, -3.2)); fx.tracer(Vector3(-3, 0.3 + i * 0.12, -3), Vector3(30, 0.3 + i * 0.12, -3.2), 2.0, Game.Record.TRACERS[i + 1][1])
	for i in 24:
		await RenderingServer.frame_post_draw
		if i in [5, 20]: get_viewport().get_texture().get_image().save_jpg("res://.ausgabe/kfx_%d.jpg" % i, 0.92)
	print("fertig"); get_tree().quit()
