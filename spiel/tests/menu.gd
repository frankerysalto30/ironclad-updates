extends Node3D
func _ready():
	var q := 1; var night := false; var pages := []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("q="): q = int(a.split("=")[1])
		elif a == "night": night = true
		else: pages.append(a)
	var v := get_viewport(); v.disable_3d = true
	var m: Node = load("res://scripts/main.gd").new(); m.auto_q = false; add_child(m)
	while m.page == null: await get_tree().process_frame
	Settings.scale = 1.0; m.world.quality(q, v); Settings.quality = q; m.world.set_time(night); Settings.night = night
	print("ready")
	for p in pages:
		var s: String = p
		m.gear_tab = 1 if s.begins_with("gearatt") else (2 if s == "camo" else (3 if s == "sold" else (4 if s == "spez" else 0)))
		if m.gear_tab > 1: Settings.camo = 11; Settings.suit = 6; Settings.skin = 1; m.tab = 0; m._open("gear")
		elif m.gear_tab == 1: Settings.atts = {m4 = ["dot", "supp", "ang", "laser", "ext"], p9 = ["reflex", "supp", "", "light", "ext"]}; Settings.primary = "m4"; Settings.secondary = "p9"; m.tab = int(s.substr(7)); m._open("gear")
		elif s.begins_with("gear"): m.tab = int(s.substr(4)); m._open("gear")
		elif s.begins_with("rec"): m.rec_tab = int(s.substr(3)); Settings.stats = {games = 34, deaths = 210, time = 21500, shots = 9000, hits = 2700, heads = 120, best = 14, far = 71, knife = 12, boom = 20}; Settings.total_kills = 540; Settings.wins = 19; Settings.xp = 98000; Settings.medals = {kopf = 120, x2 = 40, x3 = 9, x4 = 1, s5 = 12, s10 = 2, erst = 9, rache = 30, messer = 12, luft = 3, letzte = 4, schutz = 33}; Settings.wkills = {m4 = 312}; m._open("rec")
		elif s.begins_with("set"): m.set_tab = int(s.substr(3)); m._open("set")
		elif s == "pause": m._start(); for i in 30: await get_tree().process_frame
		else: m._open(s)
		if s == "pause": m._pause()
		m.view_t = 0.3 + pages.find(p); m.tm = 1.0 if s != "main" else 3.0
		for i in 3: await get_tree().process_frame
		v.disable_3d = false; await RenderingServer.frame_post_draw; await RenderingServer.frame_post_draw; await RenderingServer.frame_post_draw
		v.get_texture().get_image().save_jpg("res://.ausgabe/menu_%s%s.jpg" % [s, "_n" if night else ""], 0.92); print("shot ", s); v.disable_3d = true
	get_tree().quit()
