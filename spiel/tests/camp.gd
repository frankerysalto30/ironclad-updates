extends "res://tests/battle.gd"
# Spielt Missionen automatisch durch und prüft Orte. args: mis=0-1-…, fail=1 (einmal sterben)
func _ready():
	Settings.actions(); Settings.audio_buses(); seed(3); Lib.preload_all(); Settings.diff = int(arg("diff", "1")); var lastm := -1; var w: World
	for ms in arg("mis", "0").split("-"):
		var mi := int(ms); var md: Dictionary = Game.Campaign.M.LIST[mi]
		if md.map != lastm:
			if w: w.free()
			w = preload("res://scripts/maps.gd").make(md.map); add_child(w); w.build(); w.bake_nav(); lastm = md.map
			for i in 2: await get_tree().physics_frame
			w.quality(int(arg("q","1")), get_viewport())
		w.set_time(md.night); g = Game.new(); g.map_i = md.map; add_child(g); g.start(w, 8, {mission = mi}); var c = g.cp; var p := g.player; p.auto_drive = {x = true}
		# Orte prüfen
		var nm := get_world_3d().navigation_map; var prev: Vector3 = c.floor_(md.start); var bad := 0
		var chk := func(q: Vector3, n: String) -> void:
			var f: Vector3 = c.floor_(q); var pa := NavigationServer3D.map_get_path(nm, prev, f, true); var e := pa[pa.size() - 1].distance_to(f) if pa.size() else 99.0
			if f.distance_to(q) > 1.6 or e > 1.0: print("  ORT ", n, " ", q, " -> ", f.snappedf(0.1), " Weg endet ", snappedf(e, 0.1)); 
		for i in md.steps.size():
			var s: Dictionary = md.steps[i]
			if s.has("p"): chk.call(s.p, "Schritt %d" % (i + 1))
			for q in s.get("foes", []): chk.call(q[0], "Gegner %d" % (i + 1))
			for q in s.get("from", []): chk.call(q, "Nachschub %d" % (i + 1))
		if ms == "4": for q in [Vector3(0,0.1,-20),Vector3(2,0.1,-18),Vector3(-2,0.1,-19),Vector3(4,0.1,-17),Vector3(-4,0.1,-17),Vector3(1,0.1,-22)]: chk.call(q, "probe")
		for q in md.intel: chk.call(q[0], "Fundstück")
		var el := 0.0; var ls := -1; var died := arg("fail", "0") == "0"; var hold_err := 0.0
		var pic := int(arg("pic", "0")); if pic: _r(false)
		if pic: g.player.auto_drive = {x = true}; await _pics(g, c, p, pic); g.free(); continue
		while el < 420 and g.hud.end.is_empty():
			await get_tree().process_frame; el += get_process_delta_time(); p.hp = p.max_hp if p.alive else p.hp; if c.vip: c.vip.hp = c.vip.max_hp
			if c.si != ls: ls = c.si; print("  %5.1f Schritt %d %s Gegner %d Verbündete %d Alarm %s" % [el, c.si + 1, c.st.txt, c.left(), c.folk.values().filter(func(b): return b.alive).size(), c.alarm])
			p.auto_drive["use"] = false
			if g.countdown > 0 or c.dead_t >= 0: continue
			if not died and c.si == 2 and c.t > 1: died = true; p.hp = 1; p.spawn_t = -9; p.hurt(500, null, "chest", Vector3.UP, "Test", p.chest()); print("  gestorben, lebt ", p.alive); continue
			if c.t < 2.5: continue
			match c.st.t:
				"go", "use", "hold", "choice":
					var tp: Vector3 = c.target_()
					if tp.distance_to(p.global_position) > 1.4: p.global_position = tp + Vector3.UP * 0.1; p.reset_physics_interpolation(); if c.vip and c.vip.alive: c.vip.global_position = tp
					if c.st.t == "use": p.auto_drive["use"] = true
					elif c.st.t == "choice" and fmod(c.t, 1.0) < 0.5: p.auto_drive["use"] = true
					if c.st.t == "hold" and fmod(c.t, 2.0) < 0.02: for b in c.foes: if b.alive and randf() < 0.4: b.spawn_t = -9; b.hurt(9999, p, "chest", Vector3.FORWARD, "MK4 Vanguard", b.chest())
				"kill":
					for b in c.foes: if b.alive and fmod(c.t, 0.5) < 0.02: b.spawn_t = -9; b.hurt(400, p, "chest", Vector3.FORWARD, "MK4 Vanguard", b.chest()); break
		print("Mission ", mi + 1, " ", md.name, " fertig=", not g.hud.end.is_empty(), " Zeit ", int(el), " Sterne ", c.stars, " Fehlversuche ", c.fails, " Knoten ", get_tree().get_node_count()); g.free()
	Settings.camp = {}; Settings.fate = {}; get_tree().quit()
func _shot(n: String) -> void:
	_r(true)
	for q in int(arg("f", "4")): await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("res://.ausgabe/camp_%s.jpg" % n, 0.92); _r(false); print("shot ", n)
func _pics(gg, c, p, pic) -> void:
	var tg := arg("tag", ""); var tr := get_tree()
	var tk := func(n): for i in n: await tr.process_frame
	if pic == 3:
		g.countdown = 0.1; await tk.call(20)
		c.si = c.m.steps.size() - 1; c._next(); c.lines = []; while gg.hud.end.is_empty(): await tr.process_frame
		await tk.call(150); await _shot(tg + "ende"); return
	await tk.call(200); if pic != 2: await _shot(tg + "intro")
	await tk.call(250); await _shot(tg + "hud")
	if pic == 2:
		var si := int(arg("si", "3")); c.si = si - 1; p.global_position = c.floor_(c.m.steps[maxi(si - 1, 0)].get("p", c.m.start)); c._next(); await tk.call(int(arg("w", "60"))); await _shot(tg + "schritt"); return
	c.si = c.m.steps.size() - 1; c._next(); c.lines = []
	while gg.hud.end.is_empty(): await tr.process_frame
	await tk.call(150); await _shot(tg + "ende")
