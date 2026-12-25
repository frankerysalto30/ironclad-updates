extends "res://tests/svshot.gd"
func _ready():
	Settings.actions(); Settings.audio_buses(); seed(5); _r(false); Settings.quality = 1; Settings.scale = 1.0
	var m: Node = load("res://scripts/main.gd").new(); m.auto_q = false; add_child(m)
	while m.page == null: await get_tree().process_frame
	m._start({mode = 2}); while m.game == null: await get_tree().process_frame
	g = m.game; g.countdown = 0.05; var p := g.player; p.auto_drive = {x = true}; var ev = g.sv.ev
	for i in 10: await get_tree().process_frame
	p.money = 7350; p.global_position = g.nav_point(Vector3(1.5, 0.1, 32.6)); p.yaw = 0.0; for b in g.bots: b.set_physics_process(false)
	g.wave = 9; g.wave_left = 12; g.wave_t = 0; g.frozen = true; var a := p.global_position; var k := 0
	for q in ev.LOOT: ev.go("beute", 10 + k, a + Vector3(-2.1 + k * 1.4, 0, -4.2), q); k += 1
	ev.go("kiste", 30, a + Vector3(1.6, 0, -7.5)); ev.go("auftrag", 100, a + Vector3(-5, 0, -13), "zone"); ev.things[30].n.global_position.y = a.y + 1.2; ev.insta = 11; ev.money2 = 17; ev.go("welle", 0, Vector3.ZERO, "turbo"); g.frozen = true
	for i in 4: await get_tree().process_frame
	for i in 8: await get_tree().process_frame
	print("vor"); await snap("evt"); ev.go("karten"); m._pause("cards"); for i in 6: await get_tree().process_frame
	await snap("cards"); get_tree().quit()
