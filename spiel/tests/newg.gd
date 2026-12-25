extends Node3D
# Salve, Granatwerfer und alle neuen Waffen einmal abfeuern
func _ready():
	get_viewport().disable_3d = true; Settings.actions(); Settings.audio_buses(); Lib.preload_all()
	var w := World.new(); add_child(w); w.build(); w.bake_nav()
	for i in 6: await get_tree().physics_frame
	var g := Game.new(); add_child(g); g.start(w, 4); g.countdown = 0.05; var p := g.player; p.auto_drive = {x = true}
	for i in 20: await get_tree().physics_frame
	for b in g.bots: b.set_physics_process(false); b.global_position = Vector3(0, -50, 0)
	p.global_position = w.zones[0]
	for id in ["mk16", "sd9", "lm60", "rk74", "dm14", "gl40", "r357"]:
		p.give(id); for i in 60: await get_tree().physics_frame
		var m0: int = p.gun().mag; p.auto_drive["fire"] = true; await get_tree().physics_frame; await get_tree().physics_frame; p.auto_drive["fire"] = false
		for i in 40: await get_tree().physics_frame
		print(id, " Schuss verbraucht ", m0 - p.gun().mag, " Magazin ", m0)
	var v: Bot = g.bots[0]; var d := -p.cam.global_basis.z; p.give("gl40"); v.alive = true
	for a in 16:
		p.yaw = a * TAU / 16; p.pitch = 0.05; await get_tree().physics_frame; await get_tree().physics_frame
		if g.los(p.eye(), p.eye() - p.cam.global_basis.z * 14.0): break
	d = -p.cam.global_basis.z; v.global_position = p.global_position + Vector3(d.x, 0, d.z).normalized() * 13.0; var s0 := v.deaths; var h := v.hp
	for i in 60: await get_tree().physics_frame
	p.auto_drive["fire"] = true; await get_tree().physics_frame; await get_tree().physics_frame; p.auto_drive["fire"] = false
	for i in 200: await get_tree().physics_frame
	print("Granatwerfer: tot ", v.deaths > s0, " LP ", h, " -> ", v.hp, " eigene LP ", p.hp, " Stand ", g.teams[p.team]); get_tree().quit()
