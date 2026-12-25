extends "res://tests/battle.gd"
func _ready():
	get_viewport().disable_3d = true; var tr := get_tree()
	var m: Node = load("res://scripts/main.gd").new(); m.auto_q = false; add_child(m)
	while m.page == null: await tr.process_frame
	var M = m.Mut; Settings.daily_last = ""; Settings.daily_run = 0
	for i in 8: var d: Dictionary = M.daily("2026-12-%d" % (20 + i)); print(d.daily, " ", d.name, " Modus ", d.mode, " Karte ", d.map, " ", M.names(d.mu))
	await m._start(M.daily()); g = m.game; print("Start Modus ", g.mode, " Karte ", g.map_i, " Var ", g.mu.keys(), " Limit ", g.limit)
	g.countdown = 0.1; await tr.create_timer(1.0).timeout; g.player.auto_drive = {x = true}; g._end_team(0)
	while m.game: await tr.process_frame
	print("Serie ", Settings.daily_run, " am ", Settings.daily_last, " EP ", Settings.xp, " Seite ", m.showing, " Zeitfaktor ", Engine.time_scale)
	Settings.daily_last = "2026-12-24" if M.today() == "2026-12-25" else ""; await m._start(M.daily()); g = m.game; g.countdown = 0.1; await tr.create_timer(0.5).timeout; M.daily_win(g); print("Serie nach Vortag ", Settings.daily_run); M.daily_win(g); print("doppelt ", Settings.daily_run, " ", Settings.daily_n)
	Settings.daily_last = ""; Settings.daily_run = 0; Settings.daily_n = 0; Settings.xp = 0; Settings.save_cfg(); tr.quit()
