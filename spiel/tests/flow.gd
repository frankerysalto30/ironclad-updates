extends Node
# Kompletter Ablauf: Menüs, alle Modi, Pause, Tod, Ende, Neustart
func w(n: int) -> void:
	for i in n: await get_tree().process_frame
func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	var m: Node = load("res://scripts/main.gd").new(); add_child(m)
	while m.page == null: await w(1)
	await w(3); print("menu ok"); var ids := Weapons.LIST.keys()
	for p in ["play", "gear", "set", "info", "main"]: m._open(p); await w(3)
	m.tab = 1; m._open("gear"); await w(2)
	var prim := Weapons.primaries()
	for r in range(int(OS.get_cmdline_user_args()[0]), int(OS.get_cmdline_user_args()[1])):
		Settings.mode = r % 3; Settings.night = r == 1; Settings.primary = prim[r * 4]; await m._start(); await w(400)
		var g: Game = m.game; var p: Player = g.player
		p.auto_drive = {x = true}; p.guns = [p._gun(prim[r * 4 % 16], 1), p._gun("p9", 0)]
		# alle Waffen einmal feuern, nachladen, wechseln
		for id in ids:
			if not p.alive: g.respawn[p] = 0.0; await w(8)
			if m.game != g or g.over: break
			p.hp = 100; p.spawn_t = p.now() + 3; p.guns[p.cur] = p._gun(id, r); p.vm.setup(id, r); p.switching = 0; await w(20)
			var a := p.auto_drive; a.fire = true; await w(20); a.fire = false; var left: int = p.gun().mag
			if r == 0: print(id, " Schüsse ", Weapons.LIST[id].mag - left)
			a.reload = true; await w(4); a.reload = false; await w(int(60 * Weapons.LIST[id].reload * 1.2) + 12)
			if r == 0 and not Weapons.LIST[id].has("shells") and p.alive and p.gun().id == id and p.gun().mag != Weapons.LIST[id].mag: print("NACHLADEN FEHLT ", id, " ", p.gun().mag)
		var a := p.auto_drive
		if m.game == g and not g.over:
			for k in ["frag", "smoke", "melee", "jump", "crouch", "w2", "w1", "use", "inspect"]: a[k] = true; await w(6); a[k] = false; await w(45)
			g.have = [1, 1, 1]
			for k in ["ks1", "ks2", "ks3"]: a[k] = true; await w(2); a[k] = false; await w(60)
			await w(240); print("streak rest ", g.have, " jug ", p.jug > 0, " hp ", p.hp)
			m._pause(); var t0: float = g.time_left; await w(30); print("pause hält Zeit an: ", is_equal_approx(t0, g.time_left)); m._resume(); await w(5)
			g._end(true); await w(60 * 8)
		print("runde ", r, " beendet, menü: ", m.showing, " game null: ", m.game == null)
		if m.game: m._end_game(); m._menu()
		await w(5)
	get_tree().quit()
