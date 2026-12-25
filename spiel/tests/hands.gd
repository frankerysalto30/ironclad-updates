extends Node3D
func _ready():
	var s = load("res://assets/chars/arms.glb").instantiate(); add_child(s)
	var sk: Skeleton3D = s.find_children("*","Skeleton3D")[0]
	for i in sk.get_bone_count(): print(sk.get_bone_name(i), " ", sk.get_bone_global_rest(i).origin)
	var ik := ArmIK.new(sk)
	print(ik.hand_frame)
	for mi in s.find_children("*","MeshInstance3D",true,false): print(mi.name, mi.mesh.get_surface_count(), mi.mesh.surface_get_material(0).resource_name, mi.get_aabb())
	for f in ["Rifle_Assault_West","Shotgun_Pump_West","Pistol_Full_West","SMG_Compact_West","Sniper_Material_West"]:
		var g = load("res://assets/guns/%s.glb"%f).instantiate()
		print(f); for c in g.get_children()[0].get_children() if g.get_child_count()==1 else g.get_children(): print("  ",c.name, c.position, c.get_aabb() if c is MeshInstance3D else "")
	for f in ["Holographic_West","RedDot_West","Reflex_West","Magnified_West","Scope_West","Scope_East","RedDot_East","Reflex_East","Foregrip_West"]:
		var g = load("res://assets/guns/%s.glb"%f).instantiate()
		for mi in g.find_children("*","MeshInstance3D",true,false):
			for i in mi.mesh.get_surface_count():
				if "Glass" in mi.mesh.surface_get_material(i).resource_name:
					var a := AABB(mi.mesh.surface_get_arrays(i)[0][0],Vector3()); for v in mi.mesh.surface_get_arrays(i)[0]: a=a.expand(v)
					print(f," glass ",a)
			print(f, mi.get_aabb())
	get_tree().quit()
