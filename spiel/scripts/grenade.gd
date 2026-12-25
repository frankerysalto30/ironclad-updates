class_name Grenade
extends RigidBody3D
var game: Game
var from: Soldier
var kind := "frag"
var fuse := 3.0
var last_b := 0.0
var ghost := false     # nur Anzeige, der Werfer rechnet den Schaden

static func throw(g: Game, who: Soldier, k: String, pos: Vector3, vel: Vector3, fuse_t: float, ghost_ := false) -> void:
	if g.net and not ghost_: g.net.tell("nade", [who.nid, k, pos, vel, fuse_t])
	var n := Grenade.new(); n.ghost = ghost_; n.game = g; n.from = who; n.kind = k; n.fuse = fuse_t
	g.add_child(n); n.global_position = pos; n.linear_velocity = vel; n.angular_velocity = Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9))
	g.grenades.append(n)

func _ready() -> void:
	collision_layer = 8; collision_mask = 1; mass = 0.4; continuous_cd = true; contact_monitor = true; max_contacts_reported = 2
	var pm := PhysicsMaterial.new(); pm.bounce = 0.35; pm.friction = 0.8; physics_material_override = pm
	var cs := CollisionShape3D.new(); var s := SphereShape3D.new(); s.radius = 0.05; cs.shape = s; add_child(cs)
	angular_damp = 2.0
	if kind == "gl": collision_mask = 3; add_collision_exception_with(from); s.radius = 0.03
	var m := MeshInstance3D.new(); var c := CapsuleMesh.new(); c.radius = 0.034; c.height = 0.095; m.mesh = c
	var mt := StandardMaterial3D.new(); mt.albedo_color = Color(0.09, 0.115, 0.05) if kind != "smoke" else Color(0.28, 0.3, 0.32); mt.roughness = 0.45; mt.metallic = 0.4; m.material_override = mt; add_child(m)
	var t := MeshInstance3D.new(); var cy := CylinderMesh.new(); cy.top_radius = 0.012; cy.bottom_radius = 0.014; cy.height = 0.05; t.mesh = cy; t.position.y = 0.06
	var m2 := StandardMaterial3D.new(); m2.albedo_color = Color(0.45, 0.45, 0.42); m2.metallic = 0.9; m2.roughness = 0.35; t.material_override = m2; add_child(t)
	body_entered.connect(func(_b):
		if kind == "gl": fuse = 0.0; return
		if last_b > 0.12 and linear_velocity.length() > 0.8: last_b = 0.0; Lib.play3d(game, "nade_bounce", global_position, -2, 22))

func _physics_process(dt: float) -> void:
	last_b += dt; fuse -= dt
	if fuse <= 0.0:
		game.grenades.erase(self)
		if kind != "smoke" and ghost: pass
		elif kind == "gl": game.explode(global_position, 5.0, 150.0, from, "GL-40 Donner")
		elif kind == "frag": game.explode(global_position, 7.0, 165.0, from, "Splittergranate")
		else: game.fx.smoke(global_position)
		queue_free()
