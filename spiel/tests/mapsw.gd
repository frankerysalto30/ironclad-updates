extends Node
# Kartenwechsel über das echte Menü
func w(n: int) -> void: for i in n: await get_tree().process_frame
func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS; get_viewport().disable_3d = true
	var m: Node = load("res://scripts/main.gd").new(); m.auto_q = false; add_child(m)
	while m.page == null: await w(1)
	for i in [1, 2, 0, 0, 2]:
		m._open("play"); await w(2); Settings.map = i; m._open("play"); await w(2); var t := Time.get_ticks_msec(); m._start(); await w(3)
		while m.game == null: await w(1)
		await w(400); print("Karte ", m.map_i, " Skript ", m.world.get_script().resource_path.get_file(), " Laden ms ", Time.get_ticks_msec() - t, " lebend ", m.game.soldiers.filter(func(s): return s.alive).size(), " Welten ", m.get_children().filter(func(c): return c is World).size(), " Knoten ", get_tree().get_node_count())
		m._end_game(); m._menu(); await w(5)
	Settings.map = 0; Settings.save_cfg(); get_tree().quit()
