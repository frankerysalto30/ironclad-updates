extends Node
# Nur beobachten; Klicks und Bewegung kommen von außen (xdotool)
func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS; get_viewport().disable_3d = true
	var m: Node = load("res://scripts/main.gd").new(); add_child(m); var t := 0.0; var s := ""
	while t < 40.0:
		await get_tree().process_frame; t += get_process_delta_time()
		var n: String = m.showing + str(m.page != null)
		if m.game: n = "SPIEL captured=%s yaw=%.3f" % [Input.mouse_mode == 2, m.game.player.yaw]
		if n != s: s = n; print("%.1f %s hover=%s" % [t, n, get_viewport().gui_get_hovered_control()])
	get_tree().quit()
