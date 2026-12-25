extends "res://tests/battle.gd"
# Prüft die Wiederholung: kleines Limit, dann Bilder während der Wiedergabe
func _ready():
	var pic := arg("pic", "0") == "1"
	if pic: _r(false)
	Settings.actions(); Settings.audio_buses(); seed(int(arg("seed", "3"))); Lib.preload_all(); Settings.diff = int(arg("diff", "1")); Settings.primary = "m4"
	var w := preload("res://scripts/maps.gd").make(int(arg("map", "0"))); add_child(w); w.build(); w.bake_nav(); w.quality(1, get_viewport()); w.set_time(false)
	for i in 6: await get_tree().physics_frame
	g = Game.new(); add_child(g); g.start(w, int(arg("mode", "0"))); g.countdown = 0.2; g.limit = int(arg("lim", "4")); g.player.auto_drive = {x = true}; var fin := [false]; g.finished.connect(func(): fin[0] = true)
	var el := 0.0; var was := false; var n := 0; var t0 := 0.0; var next := 0.5
	while el < 110 and not fin[0]:
		await get_tree().process_frame; var dt := get_process_delta_time(); el += dt
		if not g.over: _drive(dt)
		if g.rp.on and not was: was = true; t0 = Time.get_ticks_msec(); print("Wiederholung ab ", el, " Schütze ", g.rp.k.nick, " Opfer ", g.rp.v.nick, " Bilder ", g.rp.clip.frames.size(), " Ereignisse ", g.rp.clip.events.size())
		if g.rp.on:
			var rel: float = g.rp.t - g.rp.clip.t
			if n < 4 and rel > [-2.5, -0.5, -0.02, 0.35][n]:
				print(" rel ", rel, " Kamera ", g.player.head.global_position.round(), " Opfer lebt ", (g.rp.body if g.rp.v == g.player else g.rp.v).alive, " vm ", g.player.vm.visible, " ads ", g.rp.ads)
				if pic:
					_r(true); for q in 3: await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_jpg("res://.ausgabe/rp%s%d.jpg" % [arg("tag", ""), n], 0.92); _r(false)
				n += 1
		elif was and t0 > 0: print("Ende ", el, " Zeitlupe ", Engine.time_scale, " Ergebnis ", g.hud.end); t0 = 0
	print("fertig ", fin[0], " Bilder ", n); get_tree().quit()
