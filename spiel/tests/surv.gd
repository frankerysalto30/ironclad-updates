extends "res://tests/battle.gd"
# Überleben: Käufe, Einheiten, alle Gegnerarten, mehrere Wellen, Tod und Rückkehr
var bad := 0
func ok(n: String, b: bool, x = "") -> void:
	if not b: bad += 1
	print("ok   " if b else "FEHLER ", n, " ", x)
func run(t: float) -> void:
	var e := 0.0
	while e < t: await get_tree().process_frame; e += get_process_delta_time(); _drive(get_process_delta_time()); if god: g.player.hp = g.player.max_hp
var god := true
func _ready():
	Settings.actions(); Settings.audio_buses(); seed(5); Lib.preload_all(); Settings.primary = "m4"; Settings.diff = 1
	var w := World.new(); add_child(w); w.build(); w.bake_nav()
	for i in 6: await get_tree().physics_frame
	g = Game.new(); add_child(g); g.start(w, 2); g.countdown = 0.2; var p := g.player; p.auto_drive = {x = true}; var sv = g.sv
	await run(0.5)
	ok("Startgeld", p.money == 500, p.money); ok("zwei Soldaten dabei", g.bots.filter(func(b): return b.team == 0 and b.alive).size() == 2)
	for q in sv.stations: ok("Station erreichbar", g.nav_point(q).distance_to(q) < 1.0, g.nav_point(q))
	sv.buy("armor"); ok("zu wenig Geld wird abgelehnt", p.armor == 0 and p.money == 500)
	p.money = 100000
	for k in ["ammo", "up", "up", "frag", "smoke", "armor", "revive", "hp", "fast", "speed", "ks0", "ks1", "ks2", "ks3", "ks4", "squad", "gun:kord", "up"]:
		var m := p.money; var c: int = sv.price(k); var no: String = sv.deny(k); sv.buy(k); ok("Kauf " + k, (p.money == m - c) == (no == ""), "%d %s" % [c, no])
	ok("Trupp steht", g.bots.filter(func(b): return b.team == 0 and b.alive).size() == 5); ok("Waffe", p.gun().id == "kord" and p.gun().lvl == 1, p.gun()); ok("Werte", p.armor == 100 and p.max_hp == 150 and p.frags == 4 and g.have == [1, 1, 1, 1, 1], g.have)
	sv.buy("gun:kr74"); p.auto_drive["ready"] = true; await run(4.0); p.auto_drive["ready"] = false; ok("Welle 1 per N", g.wave == 1, g.wave)
	g.use_streak(p, 3); g.use_streak(p, 4); await run(2); ok("Einheiten", sv.units.size() == 2)
	var t0: float = p.now(); var seen := {}
	for wv in [1, 4, 5, 7, 10]:
		if wv > 1: g.wave = wv - 1; g.wave_t = 0.05; await run(0.3)
		ok("Welle %d läuft" % wv, g.wave == wv and g.wave_left > 0, "%d Gegner %s" % [g.wave_left, sv.title(wv)]); var n := 0.0; var m0 := p.money
		while g.wave_left > 0 and n < 22.0:
			await run(1.0); n += 1.0
			for b in g.bots: if b.team == 1 and b.alive: seen[b.kind] = seen.get(b.kind, 0) + 1
		var rest := g.wave_left; n = 0
		while g.wave_left > 0 and n < 60:
			for b in g.bots: if b.team == 1 and b.alive: b.spawn_t = -9; b.hurt(9999, p, "chest", Vector3.FORWARD, "Test", b.chest())
			await run(0.5); n += 1
		await run(0.6); ok("Welle %d vorbei" % wv, g.wave_left == 0 and g.wave_t > 20, "Rest nach 22 s: %d, verdient %d, Verbündete %d" % [rest, p.money - m0, g.bots.filter(func(b): return b.team == 0 and b.alive).size()])
	print("Arten gesehen ", seen, " Abschüsse ", p.kills)
	ok("alle Arten", seen.size() >= 7); sv.units.clear()
	god = false; p.armor = 0; p.jug = 0; p.spawn_t = -9; p.hurt(9999, null, "chest", Vector3.UP, "Test", p.chest()); ok("zweite Chance", p.alive and p.hp > 100)
	p.spawn_t = -9; p.hurt(9999, null, "chest", Vector3.UP, "Test", p.chest()); await run(0.3); ok("Ende nach Tod allein", not p.alive and g.over and Settings.best_wave == 10, Settings.best_wave)
	print("FEHLER GESAMT ", bad); get_tree().quit()
