extends Node
# Zweites und drittes Leben: Treffer müssen weiter wirken
func w(n: int) -> void:
	for i in n: await get_tree().process_frame
func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS; get_viewport().disable_3d = true; seed(2)
	var m: Node = load("res://scripts/main.gd").new(); m.auto_q = false; add_child(m)
	while m.page == null: await w(1)
	await w(3); Settings.mode = 0; await m._start(); var g: Game = m.game
	while g.frozen: await w(1)
	var p := g.player; p.auto_drive = {x = true}; var bad := 0
	for life in 4:
		await w(100); var hits := 0; var far := 0; var n := 0; var foes := 0
		for b in g.bots:
			if not b.alive: continue
			n += 1; if (b.sk.global_transform * b.zone_xf[1]).origin.distance_to(b.chest()) > 0.6: far += 1
			if b.team == 0: continue
			b.spawn_t = -9; b.hp = 100; var o := b.chest() + b.global_basis.x * 0.0 + Vector3(2.0, 0, 0); if not g.los(o, b.chest()): o = b.chest() - Vector3(2, 0, 0)
			var r := g.shoot(p, o, (b.chest() - o).normalized(), Weapons.LIST.m4, "m4", o, false); hits += int(r & 1); foes += 1
		print("Leben ", life + 1, ": lebend ", n, " Trefferzonen daneben ", far, " Gegner getroffen ", hits, " von ", foes)
		for b in g.bots:
			if b.alive: b.spawn_t = -9; b.hurt(500, null, "chest", Vector3.FORWARD, "Test", b.chest())
		await w(25); var rf := 0
		for b in g.bots:
			if b.bones[1].global_position.distance_to(b.global_position) > 2.5: rf += 1
		print("  Ragdolls an falscher Stelle ", rf)
		await w(175); for b in g.bots: g.respawn.erase(b); if not b.alive: g._spawn(b)
	get_tree().quit()
