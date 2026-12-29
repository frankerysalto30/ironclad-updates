extends Node
# Zwei bis vier Prozesse: role=h (Gastgeber) oder c1,c2…; mode, versus, n=Spielerzahl
var role := "h"; var A := {}
func a(k: String, d: String) -> String: return A.get(k, d)
func w(n: int) -> void:
	for i in n: await get_tree().process_frame
func sec(t: float) -> void: await get_tree().create_timer(t).timeout
func say(s: String) -> void: print("[", role, "] ", s)
func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS; get_viewport().disable_3d = true; Settings.quality = 0; Settings.scale = 0.6
	for x in OS.get_cmdline_user_args(): A[x.split("=")[0]] = x.split("=")[1]
	role = a("role", "h"); var f := "res://.ausgabe/code_%s" % a("id", "x"); var mode := int(a("mode", "0")); var vs := a("vs", "0") == "1"; var N := int(a("n", "2"))
	var m: Node = load("res://scripts/main.gd").new(); m.name = "Main"; m.auto_q = false; add_child(m)
	while m.page == null: await w(1)
	Settings.nick = "Host" if role == "h" else "Freund-" + role; m.net.broker = "http://127.0.0.1:8098"; m.net.STUN = [["localhost", 3478]]; m._open("mp")
	if role == "c1" and a("mis", "") == "1": m.net.version = 99
	if role == "h":
		m.net.host()
		while m.net.status != "Warte auf Mitspieler": await w(1)
		var o := FileAccess.open(f, FileAccess.WRITE); o.store_string(m.net.code); o.close(); say("Code " + m.net.code)
		while m.net.players.size() < N: await w(1)
		say("Spieler " + str(m.net.players.values())); m.net.set_cfg("mode", mode); m.net.set_cfg("mu", Array(a("mu", "").split("-")) if a("mu", "") else []); m.net.set_cfg("map", int(a("map", "0"))); m.net.set_cfg("versus", vs); m.net.set_cfg("squad", a("squad", "0") == "1"); m.net.set_cfg("diff", 0); await sec(0.5)
		var sb: Button; for q in m.page.find_children("*", "Button", true, false): if q.text == "GEFECHT STARTEN": sb = q
		var at := sb.get_global_rect().get_center(); say("Startknopf im Bild %s, frei %s" % [get_viewport().get_visible_rect().encloses(sb.get_global_rect()), not sb.disabled])
		for dn in [true, false]: var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = dn; e.position = get_viewport().get_screen_transform() * at; e.global_position = e.position; Input.parse_input_event(e); await sec(0.1)
	else:
		while not FileAccess.file_exists(f): await w(5)
		await sec(0.3); m.net.join(a("ip", FileAccess.get_file_as_string(f)))
	var t0 := Time.get_ticks_msec()
	while m.game == null or m.game.waiting or m.game.frozen:
		await w(1)
		if Time.get_ticks_msec() - t0 > (90000 if a("shot", "") else 30000): say("TIMEOUT " + m.net.status); get_tree().quit(); return
	var g: Game = m.game; var p := g.player; p.auto_drive = {x = true}
	say("los Team %d Mitspieler %s" % [p.team, g.soldiers.filter(func(s): return s.human).map(func(s): return s.nick)])
	await sec(1.5)
	if a("shot", "") == "1":
		if role == "h":
			for i in 200: p.yaw += 0.05; p.auto_drive["fwd"] = i < 20 or i > 40; p.auto_drive["fire"] = i % 10 < 4; await sec(0.5)
		else:
			var o2: Soldier = null
			for s in g.soldiers: if s.human and s != p: o2 = s
			for i in 3:
				await sec(2.0); var q := o2.global_position; var dq := q + Vector3(0, 1.3, 0) - p.eye(); p.yaw = atan2(-dq.x, -dq.z); p.pitch = asin(dq.normalized().y); get_viewport().disable_3d = false; await w(2); await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_jpg("res://.ausgabe/mpr_%d.jpg" % i); get_viewport().disable_3d = true; say("bild %d Abstand %.1f" % [i, dq.length()])
		get_tree().quit(); return
	# 1) Position gegenüber der anderen Seite vergleichbar ausgeben
	var other: Bot = null
	for s in g.soldiers: if s.human and s != p: other = s
	if mode == 2 and a("rettung", "0") == "1":
		if g.master:
			for h in g.humans(): h.money = 3000
		else:
			p.global_position = g.sv.stations[0] + Vector3(1.5, 0.1, 0)
		p.gun().res = 0
		await sec(1.0)
		if not g.master: g.sv.buy("team_ammo")
		await sec(1.0)
		var supplied: bool = p.gun().res > 0
		say("Teammunition " + str(supplied))
		g.sv.want_ready()
		for i in 100:
			if g.wave_left > 0: break
			await sec(0.1)
		if g.master:
			for i in 3: g.sv.chain_kill()
			p.spawn_t = -9
			p.hurt(9999, null, "chest", Vector3.UP, "Test", p.chest())
		else:
			for i in 40:
				if g.sv.fallen() and p.money == 2600: break
				await sec(0.1)
			say("Kauf %s Geld %d, Serie %d" % [g.sv.rescue_key(), p.money, g.sv.chain])
			g.sv.buy(g.sv.rescue_key())
		await sec(2.0)
		var paid: int = other.money if g.master else p.money
		var success: bool = supplied and g.wave == 1 and g.wave_left > 0 and g.sv.dividend == 100 and paid == 800 and p.alive and other.alive
		say(("OK" if success else "FEHLER") + " Rettung, Restgeld %d, beide am Leben %s" % [paid, p.alive and other.alive])
		await sec(1.0)
		get_tree().quit(0 if success else 1)
		return
	p.auto_drive["fwd"] = true; await sec(1.0); p.auto_drive["fwd"] = false; await sec(0.6)
	say("ich %s, anderer %s Waffe %s" % [p.global_position.snappedf(0.1), other.global_position.snappedf(0.1), other.wid_now()])
	if mode == 2:
		if role == "h": for x in g.humans(): x.money = 20000
		await sec(1.0); say("Geld %d, Bots im Team am Anfang %d" % [p.money, g.bots.filter(func(b): return b.team == 0 and b.alive and not b.human).size()])
		if role == "c1":
			for k in ["armor", "ks3", "squad", "gun:kord"]: g.sv.buy(k)
			await sec(0.8); say("gekauft Weste %d Turm %d Waffe %s Geld %d" % [p.armor, g.have[3], p.gun().id, p.money]); g.use_streak(p, 3); g.use_streak(p, 3)
		else: await sec(0.8)
		p.auto_drive["ready"] = true; await sec(0.3); say("bereit %d Zeit %.0f" % [g.sv.ready_n, g.wave_t]); await sec(6.0); p.auto_drive["ready"] = false
		say("Welle %d Rest %d Einheiten %s Verbündete %d Arten %s MaxLP %s Geld %s" % [g.wave, g.wave_left, g.sv.units.map(func(u): return [u.kind, u.nid]), g.bots.filter(func(b): return b.team == 0 and b.alive and not b.human).size(), g.bots.filter(func(b): return b.team == 1 and b.alive).map(func(b): return b.kind), g.bots.filter(func(b): return b.team == 1 and b.alive).map(func(b): return b.max_hp), g.humans().map(func(h): return h.money)])
	# 2) Treffer: nächsten lebenden Gegner beschießen
	if role == "h": await sec(3.0)
	var hits := 0; var k0 := p.kills
	for i in 40:
		if not p.alive or g.over: break
		var foe: Soldier = null
		if vs or mode == 3: foe = other
		else:
			for s in g.soldiers: if s.team != p.team and s.alive: foe = s; break
		if foe == null or not foe.alive: await sec(0.1); continue
		foe.spawn_t = -9; var o := foe.chest() + Vector3(1.2, 0, 0); var w_: Dictionary = Weapons.LIST.m4
		hits += g.shoot(p, o, (foe.chest() - o).normalized(), w_, "m4", o, true) & 1; await sec(0.06)
		if p.kills > k0: break
	await sec(0.6); say("Treffer %d Kills %d anderer Kills %d Tode %d lebt %s, ich lebe %s" % [hits, p.kills, other.kills, other.deaths, other.alive, p.alive])
	if role == "h": await sec(0.5)
	# 3) Granate, Fass, Luftschlag
	if p.alive: Grenade.throw(g, p, "frag", p.eye(), Vector3(0, 3, 0) - Basis(Vector3.UP, p.yaw).z * 14, 0.7)
	await sec(1.0); var nb: int = g.world.barrels.size()
	if role == "c1" and nb: g.barrel_hit(g.world.barrels[0], 200, p)
	await sec(1.5); say("Fässer %d -> %d" % [nb, g.world.barrels.size()])
	if not p.alive and mode != 2: p.auto_drive["use"] = true; await sec(0.8); p.auto_drive["use"] = false; say("nach F lebendig %s" % p.alive)
	await sec(6.0)
	say("Stand Teams %s Zeit %d Welle %d/%d meine Kills %d alle %s" % [g.teams.map(func(x): return roundi(x)), int(g.time_left), g.wave, g.wave_left, p.kills, g.soldiers.map(func(s): return "%d:%d/%d" % [s.nid, s.kills, s.deaths])])
	var posn := []
	for s in g.soldiers: posn.append("%d%s" % [s.nid, s.global_position.snappedf(1.0)] if s.alive else "%d-" % s.nid)
	say("Orte " + str(posn))
	# 4) Ende: Gastgeber beendet, danach neues Gefecht möglich
	if a("quit", "") == role: say("trennt"); m.net.leave(); await w(20); get_tree().quit(); return
	if role == "h" and a("quit", "") == "": g._end_team(0)
	for i in 60:
		if g.rp.on: break
		await sec(0.1)
	say("Wiederholung %s %s" % [g.rp.on, [g.rp.k.nick, g.rp.v.nick] if g.rp.on else []])
	await sec(13.0 if g.rp.on or g.over else 9.0); say("danach Seite=%s Spieler=%d Status=%s Hinweis=%s" % [m.showing, m.net.players.size(), m.net.status, m.net_note])
	get_tree().quit()
