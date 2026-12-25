extends Node
# Trefferprüfung über das ganze Spiel: Gegner vor den Spieler stellen, echt schießen
func w(n: int) -> void:
	for i in n: await get_tree().process_frame
func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS; get_viewport().disable_3d = true; seed(2)
	var m: Node = load("res://scripts/main.gd").new(); m.auto_q = false; add_child(m)
	while m.page == null: await w(1)
	await w(3); Settings.mode = 0; await m._start(); var g: Game = m.game
	while g.frozen: await w(1)
	var p := g.player; var hz := maxi(20, int(1.0 / get_process_delta_time())); var tot := 0
	for t in 6:
		var b: Bot = null
		for q in g.bots:
			if q.team == 1 and q.alive: b = q; break
		p.hp = 100; p.guns[0].mag = 30; p.auto_drive = {x = true}
		b.global_position = p.global_position + Vector3(0, 0, -8 if p.global_position.z > 0 else 8); b.velocity = Vector3.ZERO; b.set_physics_process(t % 2 == 1)
		var hp0 := b.hp
		for i in hz:
			var v := b.chest() - p.cam.global_position; p.yaw = atan2(-v.x, -v.z); p.pitch = atan2(v.y, Vector2(v.x, v.z).length()); await w(1)
			p.auto_drive["ads"] = true; p.auto_drive["fire"] = i > hz / 2
		var sp: Vector3 = b.bones[1].global_position; var ps: Vector3 = PhysicsServer3D.body_get_state(b.bones[1].get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM).origin
		print("Versuch ", t, " HP ", hp0, " -> ", b.hp, " alive ", b.alive, " Bot ", b.global_position.snappedf(0.01), " Knochen ", sp.snappedf(0.01), " Physik ", ps.snappedf(0.01), " Schüsse ", 30 - p.guns[0].mag); b.set_physics_process(true)
	print("kills ", p.kills); get_tree().quit()
