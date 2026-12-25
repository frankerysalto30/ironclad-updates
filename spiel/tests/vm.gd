extends Node3D
# Waffenansicht ohne Welt: Argumente "waffe[:visier,muendung,griff,schiene,magazin]" ; ads=0..1 ; look=x ; out=name
func _ready():
	var ids := []; var ads := 1.0; var look := 0.0; var out := "vm"; var camo := 0
	for x in OS.get_cmdline_user_args():
		if x.begins_with("ads="): ads = float(x.substr(4))
		elif x.begins_with("look="): look = float(x.substr(5))
		elif x.begins_with("out="): out = x.substr(4)
		elif x == "camos": ids = range(1, 20).map(func(c): return "m4#%d" % c)
		else: ids.append(x)
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.55, 0.62, 0.7); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.7, 0.75, 0.8); e.tonemap_mode = Environment.TONE_MAPPER_ACES; we.environment = e; add_child(we)
	var s := DirectionalLight3D.new(); s.rotation = Vector3(-0.8, 0.6, 0); add_child(s)
	var cam := Camera3D.new(); cam.near = 0.025; cam.fov = 50; add_child(cam)
	var vm := ViewModel.new(); cam.add_child(vm)
	for id in ids:
		var cs: PackedStringArray = id.split("#"); camo = int(cs[1]) if cs.size() > 1 else 0; var p: PackedStringArray = cs[0].split(":")
		if p.size() > 1: vm.setup(p[0], camo, Weapons.fit(p[0], Array(p[1].split(","))))
		else: vm.setup(p[0], camo)
		vm.equip_t = 1.0
		for i in 40: vm.update(0.03, {look = Vector2(look, 0), ads = ads, sprint = 0.0, crouch = 0.0, slide = 0.0, speed = 0.0, ground = true, strafe = 0.0, trigger = false, empty = false})
		await get_tree().process_frame; await get_tree().process_frame; await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://.ausgabe/%s_%02d.png" % [out, ids.find(id)])
	get_tree().quit()
