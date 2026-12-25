extends "res://tests/battle.gd"
# Misst je Schwierigkeitsstufe, wie lange ein Gegner braucht, um den Spieler auszuschalten, und die Trefferquote.
func _ready():
	Settings.actions(); Settings.audio_buses(); seed(4); _r(false); Lib.preload_all()
	var w := World.new(); add_child(w); w.build(); w.bake_nav(); for i in 8: await get_tree().physics_frame
	var sb := StaticBody3D.new(); sb.collision_layer = 1; var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(200, 1, 200); cs.shape = bx; sb.add_child(cs); sb.position = Vector3(400, -0.5, 0); add_child(sb)
	var ids := arg("w", "m4,mp9,br17,sr7,m870").split(",")
	for d in 4:
		Settings.diff = d; g = Game.new(); add_child(g); g.start(w, 3, {diff = d}); g.countdown = 0.01; g.limit = 99999; g.time_left = 1e6
		var p := g.player; var b: Bot = g.bots[0]; var line := "%-10s" % ["Rekrut", "Soldat", "Veteran", "Elite"][d]
		for dist in [10.0, 22.0, 40.0]:
			var ts := []; var fail := 0
			for n in int(arg("n", "10")):
				b.spawn(Vector3(400, 0.05, 0), 0.0, ids[n % ids.size()]); p.spawn(Vector3(400, 0.05, -dist), PI); b.skill = clampf(g.skill + (0.08 if n % 2 else -0.08), 0.02, 1); b.spawn_t = -9; p.spawn_t = -9; g.respawn.clear(); b.aim_dir = Vector3(0, 0, -1)
				var t := 0.0; var side := 1
				while p.alive and t < 12.0:
					p.auto_drive = {x = true, left = side > 0, right = side < 0} if fmod(t, 3.0) < 2.0 else {x = true}
					await get_tree().physics_frame; t += get_physics_process_delta_time()
					if fmod(t, 0.9) < 0.017: side = -side
					if b.global_position.y < -2: break
				if p.alive: fail += 1
				else: ts.append(t)
				g.respawn.clear(); g.over = false
			ts.sort(); line += "  %2.0f m: %5.2f s (%d überlebt)" % [dist, ts[ts.size() / 2] if ts else 99.0, fail]
		print(line); g.queue_free(); await get_tree().process_frame
	get_tree().quit()
