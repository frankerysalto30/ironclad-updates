extends Node
func w(n: int) -> void:
	for i in n: await get_tree().process_frame
func key(k: int) -> void:
	for d in [true, false]:
		var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = d; Input.parse_input_event(e); await w(4)
func hold(k: int, d: bool) -> void:
	var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = d; Input.parse_input_event(e)
func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS; seed(2); var shot := "shot" in OS.get_cmdline_user_args(); get_viewport().disable_3d = true
	var m: Node = load("res://scripts/main.gd").new(); m.auto_q = false; add_child(m)
	while m.page == null: await w(1)
	Settings.primary = "m4"; Settings.secondary = "p9"; Settings.camo = 0
	await w(3); Settings.mode = 0; await m._start(); var g: Game = m.game; var p := g.player
	while g.frozen: await w(1)
	for b in g.bots: b.set_physics_process(false)
	hold(KEY_W, true); await w(30); print("gehen ", snappedf(p.velocity.length(), 0.1)); await key(KEY_SHIFT); await w(30); print("1x Umschalt ", snappedf(p.velocity.length(), 0.1), " sprint ", p.sprinting)
	await key(KEY_SHIFT); await w(30); print("nochmal ", snappedf(p.velocity.length(), 0.1), " sprint ", p.sprinting); hold(KEY_W, false)
	await key(KEY_B); print("Editor offen ", m.showing, " Zeit steht ", get_tree().paused); Settings.primary = "kr47"; m._open("gear"); await w(3)
	if shot: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("res://.ausgabe/up4.jpg")
	await key(KEY_B); print("nach Editor: Waffe ", p.gun().id, " Zweitwaffe ", p.guns[1].id, " Zeit steht ", get_tree().paused, " Maus gefangen ", Input.mouse_mode == 2)
	await key(KEY_ESCAPE); print("Pause ", m.showing); m._open("gear"); await w(2); Settings.secondary = "gr18"; await key(KEY_ESCAPE); print("zurück zu ", m.showing); await key(KEY_ESCAPE); print("Spiel läuft ", not get_tree().paused, " Zweitwaffe ", p.guns[1].id)
	p.spawn_t = -9; p.hurt(9999, g.bots[7], "chest", Vector3.FORWARD, "Test", p.chest()); await w(10); print("tot ", not p.alive); await key(KEY_F); print("nach F lebendig ", p.alive, " Klasse ", p.gun().id)
	p.spawn_t = -9; p.hurt(9999, null, "chest", Vector3.FORWARD, "Test", p.chest()); await w(280); print("ohne F nach 4 s lebendig ", p.alive)
	get_tree().quit()
