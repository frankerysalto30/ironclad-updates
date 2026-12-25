extends Node
# Echte Mausereignisse durch das ganze Spiel schicken
func w(n: int) -> void:
	for i in n: await get_tree().process_frame
func mv() -> void:
	var e := InputEventMouseMotion.new(); e.relative = Vector2(60, 25); e.position = Vector2(500, 300); e.global_position = e.position; Input.parse_input_event(e)
func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_viewport().disable_3d = true
	var m: Node = load("res://scripts/main.gd").new(); add_child(m)
	while m.page == null: await w(1)
	await w(3); await m._start(); await w(20); get_tree().root.notification(1010); print("hover-Prüfung")
	var p: Player = m.game.player
	for k in ["Countdown", "Gefecht", "nach Pause"]:
		if k == "Gefecht": await w(340)
		if k == "nach Pause": m._pause(); await w(5); mv(); await w(3); m._resume(); await w(5)
		var a := Vector2(p.yaw, p.pitch); mv(); await w(3); print(k, ": captured=", Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, " gedreht=", Vector2(p.yaw, p.pitch) - a)
	get_tree().quit()
