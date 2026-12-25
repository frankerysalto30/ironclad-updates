extends "res://tests/battle.gd"
func _ready():
	get_viewport().disable_3d = true
	var m: Node = load("res://scripts/main.gd").new(); m.auto_q = false; add_child(m); var tr := get_tree()
	while m.page == null: await tr.process_frame
	m._open("camp"); await m._start({mode = 8, map = 1, night = false, mission = 1}); g = m.game; print("Karte ", m.map_i, " Spieler ", g.player.global_position, " Papiere ", g.cp.pick.map(func(q): return q[0].position.round()))
	while g.countdown > 0: await tr.process_frame
	await tr.create_timer(0.5).timeout; print("Verbündete ", g.cp.folk.values().filter(func(b): return b.alive).map(func(b): return [b.nick, b.global_position.round()]), " Gegner ", g.cp.left())
	m._end_game(); await m._start(m.last_cfg); g = m.game; print("Neustart Mission ", g.cp.mi, " Karte ", m.map_i)
	while g.cp.si < 0: await tr.process_frame
	# Schleichen
	g.cp.raise(null) if false else null; g.cp.alarm = false; for q in g.cp.foes: q.alive = false; q.dead_t = 50.0; q.model.visible = false
	g.cp.foes.clear(); g.cp.st = {t = "go", p = Vector3(0, 0, -44), r = 1.0, quiet = true, txt = "x"}
	for f in g.cp.folk.values(): f.alive = false
	var p := g.player; p.auto_drive = {x = true}
	for front in [false, true]:
		for cr in [false, true]:
			g.cp.alarm = false; for q in g.cp.foes: q.alive = false; q.dead_t = 50.0
			g.cp.foes.clear(); var b: Bot = g.cp._foe(0, Vector3(-29, 0.1, 0), 0.0); p.global_position = g.nav_point(Vector3(-29, 0.1, 10)); p.auto_drive["crouch"] = cr; var t := 0.0
			while t < 5 and not g.cp.alarm: b.aim_dir = Vector3(0, 0, 1 if front else -1); b.global_position = g.nav_point(Vector3(-29, 0.1, 0)); await tr.physics_frame; t += 1 / 60.0
			print("vorn " if front else "hinten ", "geduckt" if p.crouching else "stehend", " Alarm ", g.cp.alarm, " nach ", snappedf(t, 0.1), " Verdacht ", snappedf(b.susp, 0.01))
	g.cp.si = 99; g.cp._win(); while m.game: await tr.process_frame
	print("Seite ", m.showing, " Mission ", m.mis + 1, " Stand ", Settings.camp); Settings.camp = {}; Settings.save_cfg(); tr.quit()
