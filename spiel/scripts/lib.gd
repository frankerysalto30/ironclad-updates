class_name Lib
## Gemeinsame Hilfen: Material-, Sound- und Modell-Cache.

static var _noise: NoiseTexture2D
static var _gun_mats := {}
static var _snd := {}

static func noise() -> NoiseTexture2D:
	if _noise == null:
		var n := FastNoiseLite.new()
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.frequency = 0.008
		n.fractal_octaves = 6
		_noise = NoiseTexture2D.new()
		_noise.noise = n
		_noise.width = 1024
		_noise.height = 1024
		_noise.seamless = true
		_noise.generate_mipmaps = true
	return _noise

static var _scenes := {}
## Modelle bleiben im Speicher, sonst lädt Godot sie im Gefecht jedes Mal neu von der Platte.
static func scene(p: String) -> PackedScene:
	if not _scenes.has(p): _scenes[p] = load("res://assets/%s.glb" % p)
	return _scenes[p]
const SOUNDS := {"fire_%s_%d": ["ak", "battle", "heavy", "pistol", "rifle", "shotgun", "smg", "sniper"], "far_%s": ["ak", "battle", "heavy", "pistol", "rifle", "shotgun", "smg", "sniper"]}
## Alles, was im Gefecht plötzlich gebraucht wird, vorab laden.
static func preload_all() -> void:
	for id in Weapons.LIST:
		var w: Dictionary = Weapons.LIST[id]; scene("guns/" + w.file)
		if w.optic: scene("guns/" + w.optic)
	for k in ["Holographic", "RedDot", "Reflex", "Magnified", "Suppressor", "Laser", "Flashlight", "Foregrip"]:
		for e in ["_West", "_East"]: gun_model(k + e, 0, false).free()
	for q in SOUNDS["far_%s"]:
		snd("far_" + q)
		for i in 3: snd("fire_%s_%d" % [q, i])
	for q in [["death", 11], ["step", 10], ["imp_conc", 4], ["imp_flesh", 4], ["imp_metal", 5], ["shell", 4], ["whiz", 4], ["explosion", 2]]:
		for i in q[1]: snd("%s_%d" % [q[0], i])
	for n in ["explosion_far", "jet", "nade_bounce", "pin", "pump", "bolt", "mag_in", "mag_out", "shell_in", "slide", "swing", "cloth", "dry", "hit", "headshot", "kill", "heart", "streak", "beep"]: snd(n)

static func snd(n: String) -> AudioStream:
	if not _snd.has(n):
		var p := "res://assets/snd/%s.wav" % n
		if not ResourceLoader.exists(p):
			p = "res://assets/snd/%s.ogg" % n
		_snd[n] = load(p)
	return _snd[n]

# [Farbe, Metall, Rauheit, Kantenfarbe, Abrieb, Art]
const GUN := {
	"Black": [Color(0.022, 0.022, 0.0225), 0.0, 0.52, Color(0.10, 0.10, 0.105), 0.55, 0],
	"Black_Lighter": [Color(0.052, 0.054, 0.059), 0.75, 0.44, Color(0.40, 0.40, 0.41), 0.75, 1],
	"Grey_Darker": [Color(0.105, 0.108, 0.115), 0.9, 0.38, Color(0.55, 0.55, 0.56), 0.8, 1],
	"Grey_Dark": [Color(0.17, 0.175, 0.18), 0.95, 0.34, Color(0.7, 0.7, 0.7), 0.8, 1],
	"Grey_Light": [Color(0.42, 0.42, 0.42), 1.0, 0.28, Color(0.8, 0.8, 0.8), 0.5, 1],
	"Grey_Lighter": [Color(0.42, 0.42, 0.42), 1.0, 0.28, Color(0.8, 0.8, 0.8), 0.5, 1],
	"Tan": [Color(0.225, 0.165, 0.098), 0.0, 0.58, Color(0.34, 0.27, 0.18), 0.5, 0],
	"Asphalt": [Color(0.012, 0.012, 0.012), 0.0, 0.85, Color(0.05, 0.05, 0.05), 0.2, 0],
	"White": [Color(0.75, 0.75, 0.72), 0.0, 0.6, Color(0.5, 0.5, 0.5), 0.2, 0],
	"Brown.Chestnut": [Color(0.27, 0.115, 0.045), 0.0, 0.42, Color(0.45, 0.27, 0.13), 0.5, 2],
	"Brown.Bole": [Color(0.22, 0.085, 0.034), 0.0, 0.40, Color(0.42, 0.22, 0.10), 0.5, 2],
	"Red.Brick": [Color(0.25, 0.10, 0.04), 0.0, 0.42, Color(0.42, 0.22, 0.10), 0.5, 2],
	"Yellow.Brass": [Color(0.78, 0.50, 0.17), 1.0, 0.27, Color(0.95, 0.75, 0.4), 0.4, 1],
	"Blue.Cerulean": [Color(0.02, 0.05, 0.08), 0.0, 0.1, Color(0.1, 0.1, 0.1), 0.0, 0],
}

static func gun_material(mname: String, camo: int, fp: bool) -> Material:
	var key := mname.trim_prefix("M_PCL_Flat_")
	var id := "%s|%d|%s" % [key, camo, fp]
	if _gun_mats.has(id):
		return _gun_mats[id]
	var m: Material
	if key == "Glass":
		var g := ShaderMaterial.new()
		g.shader = preload("res://shaders/lens.gdshader")
		g.set_shader_parameter("fp", fp)
		m = g
	else:
		var d: Array = GUN.get(key, GUN["Grey_Dark"])
		var s := ShaderMaterial.new()
		s.shader = preload("res://shaders/gun.gdshader")
		s.set_shader_parameter("base", d[0])
		s.set_shader_parameter("metal", d[1])
		s.set_shader_parameter("rough", d[2])
		s.set_shader_parameter("edge_col", d[3])
		s.set_shader_parameter("wear", d[4])
		s.set_shader_parameter("kind", d[5])
		var c := camo
		if key in ["White", "Yellow.Brass", "Grey_Light", "Grey_Lighter", "Blue.Cerulean", "Grey_Dark"]:
			c = 0
		s.set_shader_parameter("camo", c)
		s.set_shader_parameter("noise_tex", noise())
		s.set_shader_parameter("fp", fp)
		m = s
	_gun_mats[id] = m
	return m

static var _optics := {}
## Lage des Fadenkreuzes in jedem Visiermodell (Höhe, Tiefe).
const RETICLE := {"Holographic_West": Vector2(0.039, 0.0085), "Holographic_East": Vector2(0.0345, 0.0085), "RedDot_West": Vector2(0.028, 0.0055), "RedDot_East": Vector2(0.028, -0.02), "Reflex_West": Vector2(0.023, 0.014), "Reflex_East": Vector2(0.0205, -0.015), "Magnified_West": Vector2(0.0445, 0.0225), "Magnified_East": Vector2(0.0395, 0.0165)}
## Die Modelle bringen ein aufgemaltes Fadenkreuz mit. Es verdeckt das Leuchtabsehen und wandert anders mit, deshalb fliegt es raus.
static func _clear_optic(file: String, n: Node3D) -> void:
	var mi := n.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	if not _optics.has(file):
		var c: Vector2 = RETICLE[file]; var out := ArrayMesh.new(); var src := mi.mesh
		for i in src.get_surface_count():
			var mat := src.surface_get_material(i); var a := src.surface_get_arrays(i)
			var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var keep := PackedInt32Array()
			for k in range(0, ix.size(), 3):
				var flat := not "Glass" in mat.resource_name
				for q in 3:
					var v := vs[ix[k + q]]
					if absf(v.z - c.y) > 0.0006 or absf(v.x) > 0.007 or absf(v.y - c.x) > 0.0095: flat = false
				if not flat: keep.append_array([ix[k], ix[k + 1], ix[k + 2]])
			if keep.is_empty(): continue
			a[Mesh.ARRAY_INDEX] = keep
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); out.surface_set_material(out.get_surface_count() - 1, mat)
		_optics[file] = out
	mi.mesh = _optics[file]

static func box(size: Vector3, mat: String, fp: bool) -> MeshInstance3D:
	var bx := BoxMesh.new(); bx.size = size; var ar := bx.get_mesh_arrays(); var cs := PackedColorArray(); cs.resize(ar[Mesh.ARRAY_VERTEX].size()); cs.fill(Color(0.2, 1, 0)); ar[Mesh.ARRAY_COLOR] = cs
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar); var mi := MeshInstance3D.new(); mi.mesh = m; mi.material_override = gun_material(mat, 0, fp)
	if fp: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.extra_cull_margin = 2.0
	return mi

## Drehteil aus [z, Radius]-Paaren, nach vorn (-z) gebaut.
static func _turned(prof: Array, mat: String, fp: bool, sides := 20) -> MeshInstance3D:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_smooth_group(-1)
	for i in prof.size() - 1:
		for s in sides:
			var q := []
			for e in [[i, s], [i + 1, s], [i + 1, s + 1], [i, s + 1]]:
				var an: float = TAU * e[1] / sides; var p: Array = prof[e[0]]; q.append(Vector3(cos(an) * p[1], sin(an) * p[1], -p[0]))
			for t in [0, 1, 2, 0, 2, 3]: st.set_color(Color(0.22, 1, 0)); st.add_vertex(q[t])
	st.generate_normals()
	var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = gun_material(mat, 0, fp)
	if fp: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.extra_cull_margin = 2.0
	return mi

## Baut alle Aufsätze an. Liefert die Mündung ohne und mit Aufsatz, das Visier und dessen Lage.
static func attach(gun: Node3D, w: Dictionary, camo: int, fp: bool) -> Dictionary:
	var body := part(gun, "Body") as MeshInstance3D; var bb := body.get_aabb(); bb.position += body.position
	var am := part(gun, "Attach_Muzzle"); var mz: Vector3 = am.position if am else Vector3(0, bb.end.y - 0.02, bb.position.z)
	mz.z = minf(mz.z, bb.position.z)
	var r := {base = mz, muzzle = mz, optic = null, at = Vector3.ZERO}; var att: Array = w.get("att", Weapons.NONE); var side := "_East" if w.file.ends_with("East") else "_West"
	var top := part(gun, "Attach_Scope")
	if w.optic != "" and top:
		var o := gun_model(w.optic, 0, fp); r.optic = o; r.at = top.position
		var sl := part(gun, "Slide") if w.has("pistol") else null
		if sl: sl.add_child(o); o.position = top.position - sl.position; o.scale = Vector3.ONE * 0.8
		else:
			# Feste Klappvisiere ragen sonst ins Bild: Visier auf eine Erhöhung setzen.
			if RETICLE.has(w.optic):
				var up := maxf(0.0, bb.end.y + w.get("lift", 0.010) - top.position.y - RETICLE[w.optic].x)
				if up > 0.001: var rs := box(Vector3(0.022, up + 0.004, 0.05), "Black", fp); gun.add_child(rs); rs.position = r.at + Vector3(0, up * 0.5 - 0.004, 0.002); r.at.y += up
			gun.add_child(o); o.position = r.at
		for nm in ["Front Sights", "Rear Sights"]:
			var fs := part(gun, nm)
			if fs: fs.visible = false
	match att[1]:
		"supp": var s := gun_model("Suppressor" + side, camo, fp); var k := 0.72 if w.has("pistol") else 1.0; s.scale = Vector3.ONE * k; gun.add_child(s); s.position = mz; r.muzzle = mz + Vector3(0, 0, -0.14 * k)
		"comp":
			var k := 0.8 if w.has("pistol") else 1.0
			var c := _turned([[-0.004, 0.0], [-0.004, 0.0125 * k], [0.012, 0.0125 * k], [0.013, 0.009 * k], [0.018, 0.009 * k], [0.019, 0.0135 * k], [0.028, 0.0135 * k], [0.029, 0.009 * k], [0.034, 0.009 * k], [0.035, 0.0135 * k], [0.046, 0.0125 * k], [0.046, 0.006 * k], [0.03, 0.005 * k]], "Grey_Darker", fp); gun.add_child(c); c.position = mz; r.muzzle = mz + Vector3(0, 0, -0.046)
		"long":
			var pistol := w.has("pistol"); var l := 0.045 if pistol else 0.10; var q := 0.0065 if pistol else 0.0085
			if w.has("pellets"): q = 0.0125
			var c := _turned([[-0.01, 0.0], [-0.01, q * 1.3], [0.012, q * 1.3], [0.014, q], [l - 0.016, q], [l - 0.014, q * 1.35], [l, q * 1.35], [l, q * 0.6], [l - 0.02, q * 0.5]], "Grey_Darker", fp); gun.add_child(c); c.position = mz; r.muzzle = mz + Vector3(0, 0, -l)
	if att[3] != "":
		var rail := part(gun, "Attach_Rail_SideRight"); var d := gun_model(("Laser" if att[3] == "laser" else "Flashlight") + side, 0, fp); gun.add_child(d)
		if rail: d.position = rail.position; d.rotation.z = -PI / 2; d.scale = Vector3.ONE * 0.8
		else:
			var rb := part(gun, "Attach_Rail_Bottom"); d.position = rb.position if rb else Vector3(0, bb.get_center().y, bb.position.z + 0.06); d.rotation.z = PI; d.scale = Vector3.ONE * 0.62
	var m := part(gun, "Magazine") as MeshInstance3D
	if m and att[4] == "ext":
		var tp := m.get_aabb().end.y; m.scale.y = 1.32; m.position.y -= tp * 0.32
	elif m and att[4] == "fast":
		var a := m.get_aabb(); var t := box(Vector3(a.size.x * 1.25, 0.016, minf(a.size.z * 0.8, 0.075)), "Red.Brick", fp); m.add_child(t)
		var low := Vector3(0, a.position.y + 0.006, 0); var zs := 0.0; var cnt := 0
		for v: Vector3 in m.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			if v.y < a.position.y + 0.03: zs += v.z; cnt += 1
		low.z = zs / maxi(cnt, 1); t.position = low
	return r

## Lädt ein Waffen- oder Anbauteil und weist die PBR-Materialien zu.
static func gun_model(file: String, camo := 0, fp := false) -> Node3D:
	var sc := scene("guns/" + file)
	var n: Node3D = sc.instantiate()
	if file.get_slice("_", 0) in ["Holographic", "RedDot", "Reflex", "Magnified"]: n.set_meta("reticle", RETICLE[file]); _clear_optic(file, n)
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var mat := mi.mesh.surface_get_material(i)
			mi.set_surface_override_material(i, gun_material(mat.resource_name if mat else "", camo, fp))
		if fp:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.extra_cull_margin = 2.0
	return n

static func char_material(prefix: String, fp := false, tint := Color.WHITE, suit := 0) -> ShaderMaterial:
	if prefix.ends_with("_head"): suit = 0
	var id := "c|%s|%s|%s|%d" % [prefix, fp, tint, suit]
	if not _gun_mats.has(id):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/body.gdshader")
		var p := "res://assets/chars/tex/" + prefix
		m.set_shader_parameter("tex_d", load(p + "_color.jpg"))
		m.set_shader_parameter("tex_n", load(p + "_normal.jpg"))
		m.set_shader_parameter("tex_r", load(p + "_rough.jpg"))
		m.set_shader_parameter("noise_tex", noise())
		m.set_shader_parameter("fp", fp)
		m.set_shader_parameter("tint", tint); m.set_shader_parameter("suit", suit); m.set_shader_parameter("suit_k", 1.0 if prefix.ends_with("_body") else 0.85)
		_gun_mats[id] = m
	return _gun_mats[id]

static func glass_center(n: Node3D) -> Vector3:
	if n.has_meta("reticle"): var c: Vector2 = n.get_meta("reticle"); return Vector3(0, c.x, c.y)
	var a := AABB(); var first := true
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var mm := mi.mesh.surface_get_material(i)
			if mm and "Glass" in mm.resource_name:
				for v: Vector3 in mi.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
					v += mi.position
					if first: a = AABB(v, Vector3.ZERO); first = false
					else: a = a.expand(v)
	return a.get_center()

static func part(n: Node3D, nm: String) -> Node3D:
	return n.find_child(nm, true, false) as Node3D

## Haltepunkt der linken Hand (P Kontaktpunkt, n Handfläche, f Finger, a Daumen, c Krümmung, t Daumenwinkel)
static func left_hand(gun: Node3D, w: Dictionary, muzzle: Vector3, camo: int, fp: bool) -> Dictionary:
	var trig: Vector3 = part(gun, "Trigger").position
	var pump := part(gun, "Pump") as MeshInstance3D
	var mag := part(gun, "Magazine")
	if w.has("pistol"):
		return {P = trig + Vector3(-0.021, -0.058, 0.028), n = Vector3(1, 0.05, 0.1), f = Vector3(0.42, -0.22, -0.9), a = Vector3(0.05, 1, -0.2), c = [92, 92, 90, 88], t = [8, -12]}
	if pump:
		var pb := pump.get_aabb()
		return {P = pump.position + Vector3(0, pb.position.y - 0.006, pb.get_center().z), n = Vector3(0.8, 0.93, 0), f = Vector3(0.42, 0.12, -0.9), a = Vector3(-0.5, 0.85, -0.3), c = [98, 98, 96, 92], t = [22, -40]}
	var body := part(gun, "Body") as MeshInstance3D
	var rb := part(gun, "Attach_Rail_Bottom")
	var y: float = rb.position.y if rb else body.position.y + body.get_aabb().position.y
	var z := lerpf(trig.z, muzzle.z, 0.56 if w.cls != "Maschinenpistole" else 0.62)
	if rb: z = lerpf(z, rb.position.z, 0.6)
	if mag: z = minf(z, mag.position.z - 0.095)
	if w.has("grip"):
		if w.grip == "Foregrip_East": z = maxf(z, muzzle.z + 0.06)
		var g := gun_model(w.grip, camo, fp)
		gun.add_child(g)
		g.position = Vector3(0, y, z)
		return {P = Vector3(-0.006, y - 0.036, z + 0.008), n = Vector3(1, 0, -0.15), f = Vector3(0.22, 0.12, -0.96), a = Vector3(0.0, 1, 0.12), c = [100, 104, 104, 100], t = [26, 0]}
	return {P = Vector3(0.0, y - 0.008, z), n = Vector3(0.9, 0.9, 0), f = Vector3(0.42, 0.10, -0.9), a = Vector3(-0.5, 0.85, -0.3), c = [82, 82, 80, 76], t = [20, -40]}

static func play3d(parent: Node, s: String, pos: Vector3, db := 0.0, dist := 45.0, pitch := 1.0, bus := "SFX") -> void:
	var p := AudioStreamPlayer3D.new()
	p.stream = snd(s); p.volume_db = db; p.max_distance = dist; p.unit_size = dist * 0.18; p.pitch_scale = pitch * randf_range(0.96, 1.04); p.bus = bus
	p.attenuation_filter_cutoff_hz = 7000
	parent.add_child(p); p.global_position = pos; p.play(); p.finished.connect(p.queue_free)
static func play2d(parent: Node, s: String, db := 0.0, pitch := 1.0, bus := "SFX") -> void:
	var p := AudioStreamPlayer.new()
	p.stream = snd(s); p.volume_db = db; p.pitch_scale = pitch; p.bus = bus
	parent.add_child(p); p.play(); p.finished.connect(p.queue_free)
