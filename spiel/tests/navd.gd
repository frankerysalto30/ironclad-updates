extends Node3D
func _ready():
	for i in 3:
		var w = preload("res://scripts/maps.gd").make(i); add_child(w); w.build(); w.bake_nav(); var nm: NavigationMesh = w.nav.navigation_mesh; var vs := nm.get_vertices(); var o := FileAccess.open("res://.ausgabe/nav%d.txt" % i, FileAccess.WRITE)
		for p in nm.get_polygon_count():
			var l := ""
			for q in nm.get_polygon(p): l += "%.2f,%.2f,%.2f " % [vs[q].x, vs[q].y, vs[q].z]
			o.store_line(l)
		o.close(); print("halls ", w.halls, " spawns ", w.spawns); w.free()
	get_tree().quit()
