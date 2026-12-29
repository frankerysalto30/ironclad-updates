extends "res://tests/raum.gd"
# Menü, Kaufstation, Anzeige und Regeln ohne 3D-Kosten prüfen.
func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_viewport().disable_3d = true
	m = load("res://scripts/main.gd").new()
	m.auto_q = false
	add_child(m)
	while m.page == null: await w(1)
	await look("Hauptmenü")
	await pic("haupt")
	var first: Button = m.page.find_child("Ueberleben", true, false)
	first.pressed.emit()
	await w(4)
	if m.showing != "play" or Settings.mode != 2:
		print("FEHLER Schnellzugriff")
		bad += 1
	await pic("wahl")
	m._start({mode = 2})
	while not m.game: await w(1)
	var g: Game = m.game
	g.countdown = 0.05
	await w(15)
	var sv := g.sv
	var p := g.player
	p.money = 5500
	await w(3)
	for n in range(1, 61):
		var wave := sv.compose(n)
		if wave.size() != sv.count_for(n) or (n % 5 == 0 and not sv.JUGG in wave):
			print("FEHLER Wellenplan ", n)
			bad += 1
	g.wave = 4
	g.wave_t = 18
	await w(3)
	await pic("pause")
	m._pause("shop")
	for tab_idx in 3:
		m.shop_tab = tab_idx
		m._open("shop")
		await w(5)
		await pic("kauf%d" % tab_idx)
	m._resume()
	g.wave_t = 0.01
	await w(5)
	var money := p.money
	for i in 3: sv.chain_kill()
	if p.money != money + 100 or sv.dividend != 100:
		print("FEHLER Teamprämie")
		bad += 1
	await w(3)
	await pic("serie")
	sv.tick(5.1)
	if sv.chain != 0:
		print("FEHLER Serie abgelaufen")
		bad += 1
	print("Einsatz geprüft: ", bad)
	get_tree().quit(1 if bad else 0)
