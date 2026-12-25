extends "res://tests/battle.gd"
func _ready():
	get_viewport().disable_3d = true; var tr := get_tree(); var R = Game.Record
	var m: Node = load("res://scripts/main.gd").new(); m.auto_q = false; add_child(m)
	while m.page == null: await tr.process_frame
	Settings.stats = {}; Settings.medals = {}; Settings.feats = {}; Settings.wkills = {}; Settings.camp = {}
	Settings.xp = 90000; Settings.total_kills = 0; Settings.wins = 0; Settings.prestige = 0; Settings.killfx = 2; Settings.tracer = 2
	await m._start({mode = 0, map = 0, mu = ["turbo"]}); g = m.game; var p := g.player; p.auto_drive = {x = true}; g.countdown = 0.1; await tr.create_timer(0.4).timeout
	for b in g.bots: b.set_physics_process(false); b.spawn_t = -9
	var E := g.bots.filter(func(b): return b.team == 1)
	var kill := func(b, w, part, setup: Callable) -> void:
		if not b.alive: g.respawn.erase(b); g._spawn(b)
		b.spawn_t = -9; b.set_physics_process(false); p.spawn_t = -9; setup.call(); g.deal(b, 999, p, part, Vector3.FORWARD, w, b.chest())
	var no := func(): pass
	kill.call(E[0], "MK4 Vanguard", "head", no); print(1, g.got); kill.call(E[1], "MK4 Vanguard", "chest", no); kill.call(E[2], "Kampfmesser", "chest", no); kill.call(E[3], "Splittergranate", "chest", no); kill.call(E[4], "Splittergranate", "chest", no); print(2, g.got)
	g.multi_t = -99; await tr.create_timer(0.3).timeout; kill.call(E[5], "MK4 Vanguard", "chest", func(): p.sliding = 0.5; p.gun().mag = 0; p.hp = 10; p.swap_t = p.now(); g.pierced = true); print(3, g.got)
	for i in 4: p.spawn_t = -9; g.row_deaths = 3; 
	g.nemesis = E[0]; E[0].streak = 6; g.multi_t = -99; kill.call(E[0], "MK4 Vanguard", "chest", func(): E[0].streak = 6; p.sliding = 0; p.hp = 100; p.gun().mag = 20); print(4, g.got)
	print("Serie ", p.streak, " Erfolge ", Settings.feats, " Stat ", Settings.stats, " Meds HUD ", g.hud.meds.size(), " fx ", g.fx.pools.has("konf3"), R.killfx(), R.tracer())
	g.mt.on.erase("zeit"); await tr.create_timer(1.0).timeout; g._end_team(0); 
	while g.hud.end.is_empty(): await tr.process_frame
	for i in 30: await tr.process_frame
	print("Ende Spiele ", Settings.stats, " Erfolge ", Settings.feats); while m.game: await tr.process_frame
	Settings.xp = 400 * 24 * 24 + 5; print("Stufe ", Settings.level(), R.rank()); R.prestige(); print("Prestige ", Settings.prestige, " Stufe ", Settings.level(), " Konfetti offen ", R.open_(R.KILLFX[2]), " Gold ", R.open_(R.KILLFX[5]), " Regenb ", R.open_(R.TRACERS[7]), " Titel ", Settings.feats.has(25))
	for t in 4: m.rec_tab = t; m._open("rec"); for i in 3: await tr.process_frame
	if arg("keep", "0") == "0": Settings.stats = {}; Settings.medals = {}; Settings.feats = {}; Settings.wkills = {}; Settings.camp = {}
	Settings.save_cfg(); tr.quit()
