extends Node
var bad := 0
func ok(n: String, c: bool, x = "") -> void:
	print("OK   " if c else "FEHLER ", n, " ", x); bad += 0 if c else 1
func w(n: int) -> void:
	for i in n: await get_tree().process_frame
func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS; get_viewport().disable_3d = true
	var m: Node = load("res://scripts/main.gd").new(); m.auto_q = false; add_child(m)
	while m.page == null: await w(1)
	Settings.atts = {}; Settings.classes = []; Settings.cls = 0; Settings.primary = "m4"; Settings.secondary = "p9"; Settings.toggle_sprint = true
	# Jede Waffe mit jedem Aufsatz bauen
	var vm := ViewModel.new(); add_child(vm); var n := 0
	for id in Weapons.LIST:
		var o := Weapons.options(id)
		for s in 5:
			for k in o[s]:
				var a := Weapons.NONE.duplicate(); a[s] = k; vm.setup(id, 0, a); n += 1
				var e := Weapons.eff(id, a); var d: Dictionary = Weapons.LIST[id].duplicate(); d.att = a; if e == d: ok("ohne Wirkung " + id + " " + k, false)
				if s == 0 and k != "iron" and (vm.gun.find_child("*_West_root", true, false) == null and vm.gun.find_child("*_East_root", true, false) == null): ok("Visier fehlt " + id + k, false)
	vm.queue_free(); ok("Kombinationen gebaut", n > 150, n)
	m.tab = 0; m.gear_tab = 1
	for id in Weapons.LIST: m.tab = 1 if Weapons.LIST[id].has("pistol") else 0; Settings.primary = id if m.tab == 0 else "m4"; Settings.secondary = id if m.tab == 1 else "p9"; m._open("gear"); await w(1)
	for i in 4: m.gear_tab = i; m._open("gear"); await w(3)
	Settings.primary = "m4"; Settings.secondary = "p9"; m.tab = 0
	Settings.mode = 0; await m._start(); var g: Game = m.game
	while g.frozen: await w(1)
	for b in g.bots: b.set_physics_process(false)
	var p := g.player; p.auto_drive = {x = true}; await w(5)
	p.gun().mag = 10; p.gun().res = 90; Settings.set_att("m4", 4, "ext"); Settings.set_att("m4", 1, "supp"); Settings.set_att("m4", 3, "laser"); p.apply_loadout()
	ok("Aufsatz im Gefecht, Munition bleibt", p.gun().mag == 10 and p.gun().res == 90 and p.wd().mag == 45, [p.gun().mag, p.gun().res, p.wd().mag])
	await w(40); ok("Laserpunkt sichtbar", p.dot.visible)
	p.auto_drive["fire"] = true; var s0 := p.last_shot; await w(20); p.auto_drive["fire"] = false; ok("schießt gedämpft", p.last_shot > s0 and p.fired > 0, p.fired)
	Settings.set_att("m4", 3, "light"); p.apply_loadout(); await w(3); ok("Lampe an", p.lamp.visible); p.auto_drive["light"] = true; await w(3); p.auto_drive["light"] = false; await w(2); ok("Lampe mit T aus", not p.lamp.visible)
	p.gun().mag = 45; p.gun().res = 100; g.drop_gun("kr74", 0, p.global_position + Vector3.UP * 0.4); await w(4); ok("Munition eingesammelt", p.gun().res == 100 + 32, p.gun().res)
	await w(30); p.auto_drive["use"] = true; await w(2); p.auto_drive["use"] = false; ok("Waffe aufgenommen", p.gun().id == "kr74", p.gun().id)
	await w(20); p.auto_drive["use"] = true; await w(2); p.auto_drive["use"] = false; ok("eigene zurück mit Aufsätzen", p.gun().id == "m4" and p.gun().att[1] == "supp", [p.gun().id, p.gun().att])
	Settings.use_class(1); p.apply_loadout(); ok("Klasse 2", p.guns[0].id == "mp9", p.guns[0].id); Settings.use_class(0); p.apply_loadout(); ok("zurück zu Klasse 1", p.guns[0].id == "m4" and p.guns[0].att[4] == "ext")
	Settings.save_cfg(); Settings.atts = {}; Settings.classes = []; Settings.load_cfg(); ok("gespeichert", Settings.att("m4")[1] == "supp" and Settings.classes.size() == 3)
	p.hp = 100; p.spawn_t = -9; p.hurt(500, g.bots[-1], "chest", Vector3.UP, "Test", p.chest()); await w(5); ok("tot, Lampe und Laser aus", not p.lamp.visible and not p.dot.visible)
	g._end(true); await w(90); ok("Auswertung", g.over); print("FEHLER GESAMT ", bad); get_tree().quit()
