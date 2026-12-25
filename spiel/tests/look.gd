extends Node3D
# Rundgang: feste Kameras im Gefecht rendern. q=Stufe n=Nacht v=Liste
const V := [[Vector3(4.5,1.7,24),Vector3(-6,2.2,0)],[Vector3(3.5,1.6,-21),Vector3(-7,2.6,4)],[Vector3(-27,2.0,14),Vector3(-20,1.8,-10)],[Vector3(10,4.6,-30),Vector3(-6,1.0,4)],[Vector3(-22,1.7,3),Vector3(-22,1.8,-14)],[Vector3(22,1.7,8),Vector3(26,1.6,-10)],[Vector3(0,9,44),Vector3(0,0,0)],[Vector3(6,1.6,12),Vector3(12.5,1.0,4)]]
func arg(k: String, d: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(k + "="): return a.split("=")[1]
	return d
func _ready():
	get_viewport().disable_3d = true
	var w := preload("res://scripts/maps.gd").make(int(arg("map", "0"))); add_child(w); w.build(); Settings.scale = 1.0; w.set_time(arg("n","0") == "1"); w.quality(int(arg("q","2")), get_viewport())
	var c := Camera3D.new(); c.fov = 58; add_child(c); c.current = true
	var l := CanvasLayer.new(); add_child(l); var r := ColorRect.new(); var m := ShaderMaterial.new(); m.shader = load("res://shaders/post.gdshader"); r.material = m; l.add_child(r); r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for i in arg("v","0-1-2").split("-"):
		for x in arg("x","0").split("-"):
			if x == "1": for p in w.probes: p.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
			if x == "2": for p in w.probes: p.visible = false
			var VV: Array = V if arg("map", "0") == "0" else w.views; c.global_position = VV[int(i)][0]; c.look_at(VV[int(i)][1])
			for k in 2: await get_tree().process_frame
			get_viewport().disable_3d = false
			for k in int(arg("f","6")): await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("res://.ausgabe/look_%s%s.jpg" % [arg("tag","a"), i + ("" if x == "0" else "x" + x)], 0.93); print("shot ", i); get_viewport().disable_3d = true
	get_tree().quit()
