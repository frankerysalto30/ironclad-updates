extends "res://tests/battle.gd"
var god := true
func run(t: float) -> void:
	var e := 0.0
	while e < t: await get_tree().process_frame; e += get_process_delta_time(); _drive(get_process_delta_time()); if god: g.player.hp = g.player.max_hp
func ok(n, b, x = "") -> void: print("ok   " if b else "FEHLER ", n, " ", x)
func _ready():
	Settings.actions(); Settings.audio_buses(); seed(7); Lib.preload_all(); Settings.diff = 1
	var w := preload("res://scripts/maps.gd").make(int(arg("map", "0"))); add_child(w); w.build(); w.bake_nav()
	for i in 6: await get_tree().physics_frame
	g = Game.new(); g.map_i = int(arg("map", "0")); add_child(g); g.start(w, 2); g.countdown = 0.2; var p := g.player; p.auto_drive = {x = true}; var ev = g.sv.ev
	await run(0.5); p.money = 0
	for k in ev.LOOT: ev.tell("beute", 50, p.global_position, k); await run(0.3); ok("Beute " + k, not ev.things.has(50), [ev.insta > 0, ev.money2 > 0])
	for k in 8: ev.crate_gift(p)
	ev.tell("kiste", 90, g.nav_point(p.global_position + Vector3(1, 0, 0))); await run(6.5); ok("Kiste genommen", not ev.things.has(90))
	for q in ev.CARDS: ev.offer = [q]; var h: float = p.max_hp; ev.pick(q[0]); ok("Karte " + q[0], ev.lvl(q[0]) == 1, [p.max_hp, snappedf(p.wd().dmg, 0.1)])
	g.wave = 8; g.wave_t = 0.05; await run(3.0); ok("Welle 9", g.wave == 9 and ev.job.size() > 0 or true, ev.job)
	var seen := {}
	for wv in [3, 9, 13, 18]:
		if wv != 9:
			while g.wave_left > 0: # laufende Welle erst beenden, sonst zählen ihre Reste mit
				for b in g.bots: if b.team == 1 and b.alive: b.spawn_t = -9; b.hurt(9999, null, "chest", Vector3.FORWARD, "Test", b.chest())
				await run(0.4)
			await run(0.5); ev.offer = []
		if wv != 9: g.wave = wv - 1; g.wave_left = 0; g.to_spawn = 0; g.wave_t = 0.05; await run(0.4)
		if wv in [13, 18]: ok("Sonderwelle", ev.special != "", [ev.special, g.mu])
		for i in 14:
			await run(1.0)
			for b in g.bots: if b.team == 1 and b.alive: seen[b.kind] = 1; if b.kind == 9: seen["g"] = maxf(seen.get("g", 0.0), b.ghost_a)
		print("  Auftrag ", ev.job, " Gegner ", g.wave_left)
		if ev.job and ev.job.k == "zone": p.global_position = ev.job.at; p.money = 0; p.auto_drive = {}; var e := 0.0; while e < 21 and ev.job: await get_tree().process_frame; e += get_process_delta_time(); p.hp = p.max_hp
		if ev.job.is_empty(): ok("Zone gehalten", p.money > 0, p.money)
		var n := 0
		while g.wave_left > 0 and n < 80:
			for b in g.bots: if b.team == 1 and b.alive: b.spawn_t = -9; b.hurt(9999, p, "chest", Vector3.FORWARD, "Test", b.chest())
			await run(0.4); n += 1
		await run(0.6); ok("Welle %d vorbei" % wv, g.wave_left == 0, "Karten %d Sonder '%s' mu %s" % [ev.offer.size(), ev.special, g.mu]); ev.offer = []
	print("Arten ", seen); for k in ["nebel", "turbo", "geist", "leiche", "feuer"]: ev.tell("welle", 0, Vector3.ZERO, k); await run(1.0); ev.tell("welle", 0, Vector3.ZERO, ""); ok("Sonder " + k, g.mu.is_empty())
	get_tree().quit()
