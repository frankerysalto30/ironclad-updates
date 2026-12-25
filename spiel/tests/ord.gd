extends "res://tests/battle.gd"
func _ready():
	Settings.actions(); Settings.audio_buses(); Lib.preload_all(); var w := preload("res://scripts/maps.gd").make(0); add_child(w); w.build(); w.bake_nav()
	for i in 6: await get_tree().physics_frame
	g = Game.new(); add_child(g); g.start(w, 0); g.countdown = 0.1; await get_tree().create_timer(0.5).timeout
	var O = Game.Orders; Settings.wkills = {}
	for i in O.LIST.size():
		var ev: String = O.LIST[i][1]; Settings.orders = [[i, 0], [(i + 1) % O.LIST.size(), 0], [(i + 2) % O.LIST.size(), 0]]; var x := Settings.xp; O.on(g, ev, O.LIST[i][2]); assert(Settings.xp >= x + O.LIST[i][3] and Settings.orders.size() == 3 and not Settings.orders.any(func(q): return q[0] == i))
	for i in 25: O.kill(g, Weapons.LIST.m4.name, i % 2 == 0, 40, 2, 3)
	print("Rang ", O.rank("m4"), " Toasts ", g.hud.toasts.size(), " Aufträge ", Settings.orders); for q in ["Kampfmesser", "Splittergranate", "Geschützturm"]: O.kill(g, q, false, 5, 1, 1)
	print("OK"); get_tree().quit()
