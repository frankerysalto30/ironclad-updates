extends "res://tests/battle.gd"
func press(e: InputEvent, m: Node) -> void:
	e.pressed = true; m._input(e)
func _ready():
	get_viewport().disable_3d = true; var tr := get_tree()
	var m: Node = load("res://scripts/main.gd").new(); m.auto_q = false; add_child(m)
	while m.page == null: await tr.process_frame
	Settings.keys = {}; Settings.actions(); m.set_tab = 3; m._open("set"); m.binding = "reload"; var e := InputEventKey.new(); e.physical_keycode = KEY_F; press(e, m); print("R neu ", Settings.key("reload"), "  F-Aktion ", Settings.key("use"), " ", Settings.keys)
	m.binding = "crouch"; var b := InputEventMouseButton.new(); b.button_index = 8; press(b, m); m.binding = "melee"; var c := InputEventKey.new(); c.physical_keycode = KEY_C; press(c, m); print(Settings.key("crouch"), " ", Settings.key("melee"), " ", Settings.keys, " Bindung offen: '", m.binding, "'")
	m.binding = "jump"; var x := InputEventKey.new(); x.physical_keycode = KEY_ESCAPE; press(x, m); print("Esc -> Springen ", Settings.key("jump")); await tr.process_frame; await tr.process_frame; print("Seite ", m.showing)
	for a in m.BINDS: assert(InputMap.has_action(a[0]))
	# Echte Eingabe im Gefecht
	Settings.toggle_crouch = false; Settings.keys = {}; Settings.actions(); Settings.hud_scale = 0.8; Settings.foe_col = 2; await m._start({mode = 0, map = 0}); var g = m.game; g.countdown = 0.1; for i in 30: await tr.process_frame
	print("HUD ", g.hud.c.scale, g.hud.c.size, HUD.RED)
	Input.action_press("crouch"); for i in 20: await tr.physics_frame
	print("halten geduckt ", g.player.crouching); Input.action_release("crouch"); for i in 20: await tr.physics_frame
	print("los geduckt ", g.player.crouching); g.player._mark(); print("Markierung ", g.hud.pins); for i in 5: await tr.process_frame
	for q in m.get_children(): if q == g: print("läuft")
	for t in 5: m.set_tab = t; m._pause("set"); await tr.process_frame
	Settings.toggle_crouch = true; Settings.hud_scale = 1.0; Settings.foe_col = 0; Settings.keys = {}; Settings.save_cfg(); tr.quit()
