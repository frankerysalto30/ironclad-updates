extends Node
func key(k: int) -> void:
	for d in [true, false]:
		var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = d; Input.parse_input_event(e)
		for i in 6: await get_tree().process_frame
func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	var m: Node = load("res://scripts/main.gd").new(); m.auto_q = false; add_child(m)
	while m.page == null: await get_tree().process_frame
	m._start({mode = 2}); while m.game == null: await get_tree().process_frame
	var g: Game = m.game; g.countdown = 0.05
	for i in 60: await get_tree().process_frame
	g.player.global_position = Vector3(1.5, 0.1, 30.4); g.player.money = 9000
	for r in 2:
		await key(KEY_F); print("F auf: ", m.showing, " offen ", m.page != null, " Pause ", get_tree().paused, " HUD ", g.hud.visible)
		var b: Button = m.page.find_children("*", "Button", true, false)[4]; b.pressed.emit()
		for i in 4: await get_tree().process_frame
		print("gekauft Stufe ", g.player.gun().get("lvl", 0), " Geld ", g.player.money, " noch offen ", m.page != null)
		await key(KEY_F); print("F zu: offen ", m.page != null, " Pause ", get_tree().paused, " HUD ", g.hud.visible)
	await key(KEY_B); print("B: offen ", m.page != null, " Hinweis ", g.hud.note_s)
	await key(KEY_N); print("N: Zeit ", g.wave_t); await key(KEY_6); get_tree().quit()
