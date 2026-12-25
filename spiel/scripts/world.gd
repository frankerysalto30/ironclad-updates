class_name World
extends Node3D
## Baut die Karte "TERMINAL" komplett im Code: Geometrie, Materialien, Licht, Navigation.

const HX := 38.0   # halbe Breite
const HZ := 46.0   # halbe Länge

var mats := {}
var chunks := {}         # "mat|cx|cz" -> SurfaceTool
var body: StaticBody3D
var occ: Array = []
var nav: NavigationRegion3D
var env: Environment
var sun: DirectionalLight3D
var fill: DirectionalLight3D
var spawns := [[], []]
var flags: Array[Vector3] = []
var zones: Array[Vector3] = []     # Stützpunkte in fester Reihenfolge
var cover: Array[Vector3] = []
var cont_mesh := {}
var cont_mats := {}
var barrels: Array[Node3D] = []
var rng := RandomNumberGenerator.new()
var lamps: Array[Light3D] = []
var props_cache := {}
var probes: Array[ReflectionProbe] = []
var kinds: Array[String] = []     # Oberfläche je Kollisionsform
var foot: Array = []              # Grundrisse für die Minikarte
var kind := "concrete"

func mat(n: String) -> ShaderMaterial:
	return mats[n]

func _mk(n: String, tex: String, scale: float, o := {}) -> void:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/env.gdshader")
	m.set_shader_parameter("tex_d", load("res://assets/tex/%s_d.jpg" % tex))
	m.set_shader_parameter("tex_n", load("res://assets/tex/%s_n.jpg" % tex))
	m.set_shader_parameter("tex_arm", load("res://assets/tex/%s_arm.jpg" % tex))
	m.set_shader_parameter("noise_tex", Lib.noise())
	m.set_shader_parameter("scale", scale); m.set_shader_parameter("snow", cover_k); m.set_shader_parameter("snow_c", cover_c)
	for k in o: m.set_shader_parameter(k, o[k])
	mats[n] = m

func build() -> void:
	rng.seed = 7
	body = StaticBody3D.new(); body.collision_layer = 1; body.collision_mask = 0
	body.add_to_group("nav"); add_child(body)
	_mk("asphalt", "asphalt_02", 0.28, {wet = 0.72, grime = 0.0, yard = 1.0})
	_mk("asphalt2", "worn_asphalt", 0.3, {wet = 0.6, grime = 0.0})
	_mk("floor", "hangar_concrete_floor", 0.25, {wet = 0.0, grime = 0.0, normal_k = 0.45, rough_mul = 0.7, panel = Vector2(4.0, 4.0)})
	_mk("concrete", "concrete_wall_008", 0.4, {panel = Vector2(2.5, 1.5), ties = 1.0, damp = 0.8, grime = 0.7, edge = 0.6})
	_mk("concrete2", "concrete_floor_worn_001", 0.35, {damp = 0.6, grime = 0.5, edge = 0.6})
	_mk("brick", "red_brick_03", 0.42, {damp = 0.7, grime = 0.5, edge = 0.3})
	_mk("sheet", "corrugated_iron_02", 0.5, {grime = 0.8, tint = Color(0.75, 0.8, 0.85), metal_mul = 0.4, damp = 0.4})
	_mk("sheet2", "factory_wall", 0.4, {grime = 0.8, tint = Color(0.20, 0.27, 0.32), tint_mix = 0.85, damp = 0.5, metal_mul = 0.3})
	_mk("roof", "worn_corrugated_iron", 0.4, {grime = 0.6, metal_mul = 0.5})
	_mk("steel", "green_metal_rust", 0.5, {grime = 0.5, tint = Color(0.16, 0.19, 0.2), tint_mix = 0.9, edge = 1.0, metal_mul = 0.5})
	_mk("yellow", "green_metal_rust", 0.5, {grime = 0.6, tint = Color(0.62, 0.34, 0.03), tint_mix = 0.95, edge = 1.0, metal_mul = 0.3})
	_mk("redsteel", "rusty_painted_metal", 0.4, {grime = 0.6, tint = Color(0.45, 0.10, 0.05), tint_mix = 0.7, edge = 1.0, metal_mul = 0.3})
	_mk("grate", "metal_plate", 0.8, {grime = 0.2, edge = 0.8, metal_mul = 0.8})
	_mk("rust", "rusty_metal_02", 0.5, {grime = 0.4, edge = 0.5})
	_mk("ply", "plywood", 0.5, {grime = 0.5, edge = 0.5})
	_mk("rubble", "rubble", 0.4, {grime = 0.2})
	_mk("shutter", "painted_metal_shutter", 0.45, {grime = 0.8, damp = 0.5, tint = Color(0.5, 0.52, 0.5)})
	_mk("white", "concrete_floor_worn_001", 0.35, {tint = Color(1.5, 1.5, 1.45), grime = 0.4})
	_mk("rubber", "asphalt_02", 1.2, {tint = Color(0.035, 0.035, 0.038), tint_mix = 1.0, grime = 0.0, edge = 0.0, metal_mul = 0.0, normal_k = 0.3})
	_mk("lineY", "concrete_floor_painted", 0.6, {tint = Color(1.0, 0.55, 0.06), tint_mix = 0.9, grime = 0.0, wet = 0.6, edge = 0.0})
	_mk("lineW", "concrete_floor_painted", 0.6, {tint = Color(0.9, 0.9, 0.85), tint_mix = 0.9, grime = 0.0, wet = 0.6, edge = 0.0})
	_layout(); _shelter()
	_commit()
	_lighting()
	_commit()
	_points()

## Andere Karten überschreiben ab hier: _layout, _lights, _points und die Lichtwerte.
func _layout() -> void:
	_ground(); _perimeter(); _warehouse(); _office(); _yard(); _props(); _backdrop(); _detail()
var cover_k := 0.0                 # Schnee oder Sand auf allen Oberseiten
var cover_c := Color(0.86, 0.90, 0.96)
var frame_m := "steel"             # Material für Tür- und Fensterrahmen
var door_frames := true
var sill_m := "concrete2"
var sky_file := "res://assets/sky/sky.hdr"
var day := {sky = 1.0, sun = 3.4, sun_c = Color(1.0, 0.80, 0.58), amb = 1.0, amb_c = Color(0.60, 0.565, 0.52), sky_mix = 0.55, gi = 2.1, fog = Color(0.62, 0.58, 0.56), vfog = 0.0028, dist = 0.0009, sat = 1.10, exp = 1.3}
var dark := {sky = 0.085, sun = 0.95, sun_c = Color(0.55, 0.7, 1.0), amb = 0.85, amb_c = Color(0.36, 0.48, 0.72), sky_mix = 0.35, gi = 5.0, fog = Color(0.03, 0.045, 0.07), vfog = 0.010, dist = 0.004, sat = 0.95, exp = 1.75}
var halls := [Rect2(-33.5, -19, 21, 38), Rect2(18, -13, 15, 26)]     # Gebäude auf der Minikarte
var stations: Array[Vector3] = [Vector3(1.5, 0, 28.5), Vector3(0, 0, 0), Vector3(-1.5, 0, -28.5)]
var views := [[Vector3(4.5, 1.7, 24), Vector3(-6, 2.2, 0)], [Vector3(3.5, 1.6, -21), Vector3(-7, 2.6, 4)], [Vector3(-27, 2.0, 14), Vector3(-20, 1.8, -10)], [Vector3(10, 4.6, -30), Vector3(-6, 1.0, 4)]]
var raining := false
## Nässe und Regenringe auf allen Flächen im Freien
func wet_rain(k: float) -> void:
	raining = k > 0.0
	for n in mats: if mats[n] is ShaderMaterial and mats[n].shader == preload("res://shaders/env.gdshader"): mats[n].set_shader_parameter("rain", k if not n in ["floor"] else 0.0)
func _weather(night: bool) -> void:
	if night and not rain: _make_rain()
	if rain: rain.visible = night; rain.emitting = night
	wet_rain(0.8 if night else 0.0)

# ---------------------------------------------------------------- Geometrie
func _st(m: String, p: Vector3) -> SurfaceTool:
	var k := "%s|%d|%d" % [m, floori(p.x / 20.0), floori(p.z / 20.0)]
	if not chunks.has(k):
		var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); chunks[k] = s
	return chunks[k]

func quad(s: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, na: Vector3, nb: Vector3, nc: Vector3, nd: Vector3, col: Color) -> void:
	var fn := (b - a).cross(c - a)
	var fl := fn.dot(na + nb + nc + nd) > 0
	var v := [a, b, c, a, c, d]; var n := [na, nb, nc, na, nc, nd]
	if fl: v = [a, c, b, a, d, c]; n = [na, nc, nb, na, nd, nc]
	for i in 6:
		s.set_color(col); s.set_normal(n[i]); s.add_vertex(v[i])

## Quader mit gefasten Kanten; c = Mitte
func box_mesh(s: SurfaceTool, x: Transform3D, size: Vector3, bev := 0.02) -> void:
	var h := size * 0.5
	bev = minf(bev, minf(h.x, minf(h.y, h.z)) * 0.45)
	var ax := [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
	var B := x.basis
	for i in 3:
		var u: Vector3 = ax[(i + 1) % 3]; var v: Vector3 = ax[(i + 2) % 3]; var w: Vector3 = ax[i]
		var hu := h.dot(u) - bev; var hv := h.dot(v) - bev; var hw := h.dot(w)
		for sg in [-1.0, 1.0]:
			var n: Vector3 = w * sg; var c: Vector3 = n * hw
			var wn := B * n
			quad(s, x * (c - u * hu - v * hv), x * (c + u * hu - v * hv), x * (c + u * hu + v * hv), x * (c - u * hu + v * hv), wn, wn, wn, wn, Color(0, 0, 0))
		# Fasen entlang Achse w
		var lw := hw - bev
		for su in [-1.0, 1.0]:
			for sv in [-1.0, 1.0]:
				var p1: Vector3 = u * su * (hu + bev) + v * sv * hv
				var p2: Vector3 = u * su * hu + v * sv * (hv + bev)
				var n1: Vector3 = B * (u * su); var n2: Vector3 = B * (v * sv)
				quad(s, x * (p1 - w * lw), x * (p1 + w * lw), x * (p2 + w * lw), x * (p2 - w * lw), n1, n1, n2, n2, Color(1, 0, 0))

func box(m: String, c: Vector3, size: Vector3, rot_y := 0.0, col := true, bev := 0.02, tilt := Vector3.ZERO) -> void:
	var x := Transform3D(Basis.from_euler(Vector3(tilt.x, rot_y, tilt.z)), c)
	box_mesh(_st(m, c), x, size, bev)
	if col:
		kind = "metal" if m in ["steel", "sheet", "sheet2", "roof", "yellow", "redsteel", "grate", "rust", "shutter"] else ("wood" if m == "ply" else "concrete")
		collider(x, size)
		kind = "concrete"

func collider(x: Transform3D, size: Vector3) -> void:
	var cs := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = size
	cs.shape = b; cs.transform = x; body.add_child(cs)
	kinds.append(kind)
	if size.y > 0.6 and size.x < 60 and size.z < 60 and x.origin.y - size.y * 0.5 < 1.5: foot.append([x, size])

func occluder(c: Vector3, size: Vector3, rot_y := 0.0) -> void:
	var o := OccluderInstance3D.new(); var b := BoxOccluder3D.new(); b.size = size * 0.97
	o.occluder = b; o.position = c; o.rotation.y = rot_y; add_child(o)

## Wand mit Öffnungen. a->b Grundlinie, holes: [Start, Ende, Unterkante, Oberkante] entlang der Wand
func wall(m: String, a: Vector3, b: Vector3, h: float, th: float, holes := [], m2 := "", split := 0.0) -> void:
	var d := (b - a); var L := d.length(); d /= L
	var ry := atan2(-d.z, d.x)
	var cuts := [0.0, L]
	for q in holes: cuts.append(q[0]); cuts.append(q[1])
	cuts.sort()
	for i in cuts.size() - 1:
		var s0: float = cuts[i]; var s1: float = cuts[i + 1]
		if s1 - s0 < 0.01: continue
		var mid := (s0 + s1) * 0.5
		var spans := [[0.0, h]]
		for q in holes:
			if mid > q[0] and mid < q[1]:
				var ns := []
				for sp in spans:
					if q[2] > sp[0]: ns.append([sp[0], minf(q[2], sp[1])])
					if q[3] < sp[1]: ns.append([maxf(q[3], sp[0]), sp[1]])
				spans = ns
		for sp in spans:
			var parts := [[sp[0], sp[1], m]]
			if m2 != "" and sp[0] < split and sp[1] > split: parts = [[sp[0], split, m], [split, sp[1], m2]]
			elif m2 != "" and sp[0] >= split: parts = [[sp[0], sp[1], m2]]
			for p in parts:
				if p[1] - p[0] < 0.01: continue
				var c: Vector3 = a + d * mid + Vector3.UP * (p[0] + p[1]) * 0.5
				box(p[2], c, Vector3(s1 - s0 + (0.0 if m2 == p[2] else 0.0), p[1] - p[0], th if p[2] == m else th * 0.6), ry, true, 0.0015)
				if (s1 - s0) > 3.0 and (p[1] - p[0]) > 2.0: occluder(c, Vector3(s1 - s0, p[1] - p[0], th * 0.5), ry)
	for q in holes: # Rahmen
		if q[2] <= 0.1 and not door_frames: continue
		var c0 = a + d * ((q[0] + q[1]) * 0.5); var wd: float = q[1] - q[0]
		box(frame_m, c0 + Vector3.UP * (q[3] + 0.04), Vector3(wd + 0.24, 0.12, th + 0.12), ry, false)
		if q[2] > 0.1: box(sill_m, c0 + Vector3.UP * (q[2] - 0.02), Vector3(wd + 0.3, 0.1, th + 0.2), ry, false)
		for e in [q[0] - 0.04, q[1] + 0.04]:
			box(frame_m, a + d * e + Vector3.UP * (q[2] + q[3]) * 0.5, Vector3(0.12, q[3] - q[2], th + 0.1), ry, false)

func _commit() -> void:
	for k: String in chunks:
		var s: SurfaceTool = chunks[k]
		s.index()
		var mi := MeshInstance3D.new(); mi.mesh = s.commit(); mi.material_override = mats[k.get_slice("|", 0)]
		mi.gi_mode = GeometryInstance3D.GI_MODE_STATIC
		add_child(mi)
	chunks.clear()

## Überdachte Bereiche [x0, z0, x1, z1, Höhe], dort liegt weder Schnee noch Sand
var roofs := []
func _shelter() -> void:
	var v := PackedVector4Array(); var h := PackedFloat32Array(); v.resize(8); h.resize(8)
	for i in mini(8, roofs.size()): v[i] = Vector4(roofs[i][0], roofs[i][1], roofs[i][2], roofs[i][3]); h[i] = roofs[i][4]
	for m in mats.values(): if m is ShaderMaterial: m.set_shader_parameter("inner", v); m.set_shader_parameter("inner_h", h); m.set_shader_parameter("inner_n", mini(8, roofs.size()))
func _outside(p: Vector3) -> bool: return not roofs.any(func(q): return p.x > q[0] and p.x < q[2] and p.z > q[1] and p.z < q[3] and p.y < q[4])
var _cap: ShaderMaterial
func _snowcap() -> ShaderMaterial:
	if _cap == null: _cap = ShaderMaterial.new(); _cap.shader = preload("res://shaders/snowcap.gdshader"); _cap.set_shader_parameter("noise_tex", Lib.noise()); _cap.set_shader_parameter("snow_c", cover_c)
	return _cap

# ---------------------------------------------------------------- Container
func _container_mesh(kind: String) -> ArrayMesh:
	if cont_mesh.has(kind): return cont_mesh[kind]
	var L := 6.06; var W := 2.44; var H := 2.6
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var I := Transform3D.IDENTITY
	# Rahmen
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			box_mesh(s, Transform3D(Basis(), Vector3(sx * (W / 2 - 0.08), H / 2, sz * (L / 2 - 0.08))), Vector3(0.16, H, 0.16), 0.02)
			for y in [0.06, H - 0.06]: box_mesh(s, Transform3D(Basis(), Vector3(sx * (W / 2 - 0.085), y, sz * (L / 2 - 0.09))), Vector3(0.19, 0.12, 0.2), 0.015)
		box_mesh(s, Transform3D(Basis(), Vector3(sx * (W / 2 - 0.05), H - 0.05, 0)), Vector3(0.1, 0.1, L - 0.2), 0.015)
		box_mesh(s, Transform3D(Basis(), Vector3(sx * (W / 2 - 0.06), 0.09, 0)), Vector3(0.12, 0.17, L - 0.2), 0.015)
	for sz in [-1.0, 1.0]:
		box_mesh(s, Transform3D(Basis(), Vector3(0, H - 0.06, sz * (L / 2 - 0.06))), Vector3(W - 0.2, 0.12, 0.12), 0.015)
		box_mesh(s, Transform3D(Basis(), Vector3(0, 0.08, sz * (L / 2 - 0.06))), Vector3(W - 0.2, 0.16, 0.12), 0.015)
	# Wellblech: Trapezprofil
	var corr := func(o: Vector3, dir: Vector3, up: Vector3, nrm: Vector3, len: float, hgt: float, depth: float, n: int):
		var pr := [0.0, 0.32, 0.5, 0.82, 1.0]; var de := [0.0, 0.0, 1.0, 1.0, 0.0]
		for i in n:
			for j in 4:
				var p0: Vector3 = o + dir * (len * (i + pr[j]) / n) - nrm * depth * de[j]
				var p1: Vector3 = o + dir * (len * (i + pr[j + 1]) / n) - nrm * depth * de[j + 1]
				for sd in ([1.0, -1.0]):
					var nn: Vector3 = (p1 - p0).cross(up).normalized()
					if nn.dot(nrm) < 0: nn = -nn
					nn *= sd
					var of: Vector3 = nrm * (0.0 if sd > 0 else -0.012)
					quad(s, p0 + of, p1 + of, p1 + up * hgt + of, p0 + up * hgt + of, nn, nn, nn, nn, Color(0.05 if j % 2 == 1 else 0.0, 0, 0))
	for sx in [-1.0, 1.0]:
		corr.call(Vector3(sx * (W / 2 - 0.02), 0.15, -L / 2 + 0.15), Vector3.BACK, Vector3.UP, Vector3(sx, 0, 0), L - 0.3, H - 0.24, 0.045, 20)
	corr.call(Vector3(-W / 2 + 0.1, H - 0.015, -L / 2 + 0.1), Vector3.BACK, Vector3.RIGHT, Vector3.UP, L - 0.2, W - 0.2, 0.025, 20)
	box_mesh(s, Transform3D(Basis(), Vector3(0, 0.10, 0)), Vector3(W - 0.2, 0.1, L - 0.2), 0.005)
	# Türseite (+Z) / Rückwand (-Z)
	if kind == "closed":
		corr.call(Vector3(-W / 2 + 0.15, 0.15, -L / 2 + 0.03), Vector3.RIGHT, Vector3.UP, Vector3(0, 0, -1), W - 0.3, H - 0.25, 0.045, 8)
		_doors(s, L, W, H, 0.0)
	elif kind == "half":
		corr.call(Vector3(-W / 2 + 0.15, 0.15, -L / 2 + 0.03), Vector3.RIGHT, Vector3.UP, Vector3(0, 0, -1), W - 0.3, H - 0.25, 0.045, 8)
		_doors(s, L, W, H, 2.0)
	else:
		_doors(s, L, W, H, 1.75)
		_doors(s, -L, W, H, 1.75)
	s.index()
	cont_mesh[kind] = s.commit()
	return cont_mesh[kind]

func _doors(s: SurfaceTool, L: float, W: float, H: float, open: float) -> void:
	var sg := signf(L)
	for sx in [-1.0, 1.0]:
		var hinge := Vector3(sx * (W / 2 - 0.1), 0, L / 2 - sg * 0.03)
		var R := Basis(Vector3.UP, sx * open * sg)
		var x := Transform3D(R, hinge)
		var dw := W / 2 - 0.13
		box_mesh(s, x * Transform3D(Basis(), Vector3(-sx * dw / 2, H / 2, 0)), Vector3(dw, H - 0.34, 0.045), 0.01)
		for y in [0.45, 0.95, 1.5, 2.1]:
			box_mesh(s, x * Transform3D(Basis(), Vector3(-sx * dw / 2, y, sg * 0.03)), Vector3(dw - 0.08, 0.16, 0.03), 0.012)
		for r in [0.3, 0.75]:
			box_mesh(s, x * Transform3D(Basis(), Vector3(-sx * dw * r, H / 2, sg * 0.075)), Vector3(0.035, H - 0.2, 0.035), 0.008)
			box_mesh(s, x * Transform3D(Basis(), Vector3(-sx * dw * (r + 0.1), 1.15, sg * 0.1)), Vector3(0.26, 0.04, 0.02), 0.005)

const PAINTS := [Color(0.42, 0.055, 0.03), Color(0.035, 0.12, 0.26), Color(0.52, 0.22, 0.03), Color(0.05, 0.19, 0.12), Color(0.36, 0.37, 0.36), Color(0.28, 0.035, 0.03), Color(0.05, 0.20, 0.27), Color(0.16, 0.17, 0.18)]
const LINES := ["NORDFRACHT", "HANSA LINE", "KESTREL", "OCEANIC", "BALTIKA", "MERIDIAN", "VOSS CARGO", "TRITON"]

func lb_col(col: int) -> Color: return Color(0.75, 0.74, 0.70, 0.82) if col != 4 else Color(0.08, 0.12, 0.2, 0.85)
func container(p: Vector3, ry := 0.0, kind := "closed", col := -1) -> void:
	if col < 0: col = rng.randi() % PAINTS.size()
	var sd := rng.randi() % 3
	var k := "%d|%d" % [col, sd]
	if not cont_mats.has(k):
		var m := ShaderMaterial.new(); m.shader = preload("res://shaders/container.gdshader")
		m.set_shader_parameter("tex_d", load("res://assets/tex/green_metal_rust_d.jpg")); m.set_shader_parameter("tex_n", load("res://assets/tex/green_metal_rust_n.jpg")); m.set_shader_parameter("tex_arm", load("res://assets/tex/green_metal_rust_arm.jpg"))
		m.set_shader_parameter("rust_d", load("res://assets/tex/rusty_metal_02_d.jpg")); m.set_shader_parameter("rust_n", load("res://assets/tex/rusty_metal_02_n.jpg"))
		m.set_shader_parameter("noise_tex", Lib.noise()); m.set_shader_parameter("paint", PAINTS[col]); m.set_shader_parameter("seed", col * 0.37 + sd * 0.21); m.set_shader_parameter("rust", 0.25 + sd * 0.25)
		m.set_shader_parameter("snow", cover_k); m.set_shader_parameter("snow_c", cover_c); cont_mats[k] = m
	var mi := MeshInstance3D.new(); mi.mesh = _container_mesh(kind); mi.material_override = cont_mats[k]
	mi.position = p; mi.rotation.y = ry; mi.gi_mode = GeometryInstance3D.GI_MODE_STATIC
	add_child(mi)
	var X := mi.transform
	self.kind = "metal"
	if kind == "closed":
		collider(X * Transform3D(Basis(), Vector3(0, 1.3, 0)), Vector3(2.44, 2.6, 6.06))
		occluder(X * Vector3(0, 1.3, 0), Vector3(2.36, 2.52, 5.95), ry)
	else:
		for sx in [-1.0, 1.0]: collider(X * Transform3D(Basis(), Vector3(sx * 1.185, 1.3, 0)), Vector3(0.09, 2.6, 6.06))
		collider(X * Transform3D(Basis(), Vector3(0, 2.56, 0)), Vector3(2.44, 0.1, 6.06))
		collider(X * Transform3D(Basis(), Vector3(0, 0.08, 0)), Vector3(2.44, 0.15, 6.06))
		if kind == "half": collider(X * Transform3D(Basis(), Vector3(0, 1.3, -2.98)), Vector3(2.44, 2.6, 0.1))
	self.kind = "concrete"
	for sx in [-1.0, 1.0]:
		var lb := Label3D.new(); lb.text = LINES[col]; lb.font_size = 220; lb.pixel_size = 0.0028; lb.outline_size = 0
		lb.modulate = Color(0.75, 0.74, 0.70, 0.82) if col != 4 else Color(0.08, 0.12, 0.2, 0.85); lb.shaded = true; lb.double_sided = false
		lb.alpha_cut = Label3D.ALPHA_CUT_DISABLED; lb.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		lb.position = Vector3(sx * 1.212, 1.62, 0); lb.rotation.y = sx * PI / 2; lb.visibility_range_end = 60
		mi.add_child(lb)
	var no := "%s %06d %d" % [["NFRU", "HSLU", "KSTU", "OCNU", "BLTU", "MRDU", "VSCU", "TRTU"][col], absi(hash(p)) % 1000000, absi(hash(p)) % 10]
	for q in [[no, Vector3(1.216, 2.28, 2.1), PI / 2, 54], [no, Vector3(-1.216, 2.28, -2.1), -PI / 2, 54], ["22G1", Vector3(1.216, 2.06, 2.42), PI / 2, 44], ["22G1", Vector3(-1.216, 2.06, -2.42), -PI / 2, 44]] + ([[no, Vector3(0.52, 2.27, 3.10), 0.0, 40], ["MAX. BRUTTO  30.480 KG\nTARA                    2.230 KG\nNUTZLAST       28.250 KG\nVOLUMEN        33,2 CU.M", Vector3(0.52, 1.80, 3.10), 0.0, 22]] if kind == "closed" else []):
		var t := Label3D.new(); t.text = q[0]; t.font = preload("res://assets/font/BarlowCondensed-SemiBold.ttf"); t.font_size = q[3]; t.pixel_size = 0.0028; t.outline_size = 0; t.modulate = lb_col(col); t.shaded = true; t.double_sided = false; t.position = q[1]; t.rotation.y = q[2]; t.visibility_range_end = 26; t.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC; mi.add_child(t)

# ---------------------------------------------------------------- Props
func prop(n: String, p: Vector3, ry := 0.0, node := "", sc := 1.0, col := true, parent: Node3D = null) -> Node3D:
	if not props_cache.has(n): props_cache[n] = load("res://assets/props/%s/%s.gltf" % [n, n])
	var o: Node3D = props_cache[n].instantiate()
	if node != "":
		var keep := o.find_child(node, true, false) as Node3D
		if keep:
			keep.owner = null
			var np := Node3D.new(); keep.get_parent().remove_child(keep); np.add_child(keep); keep.position = Vector3.ZERO
			o.free(); o = np
	o.position = p; o.rotation.y = ry; o.scale = Vector3.ONE * sc
	(parent if parent else self).add_child(o)
	var bb := AABB(); var first := true
	for mi: MeshInstance3D in o.find_children("*", "MeshInstance3D", true, false):
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED if mi.get_aabb().size.length() < 1.2 else GeometryInstance3D.GI_MODE_STATIC
		var a := (o.global_transform.affine_inverse() * mi.global_transform) * mi.get_aabb()
		bb = a if first else bb.merge(a); first = false
		if a.size.length() < 1.0: mi.visibility_range_end = 45.0
		if cover_k > 0.5 and parent == null and _outside(p): mi.material_overlay = _snowcap()
	if col:
		kind = "concrete" if n.begins_with("concrete") or n.begins_with("nama") else ("wood" if "wooden" in n or "crate" in n or "cardboard" in n else "metal")
		collider(o.transform.orthonormalized() * Transform3D(Basis(), bb.get_center() * sc), bb.size * sc)
		kind = "concrete"
	return o

func barrel(p: Vector3) -> void:
	var o := prop("Barrel_01", p, rng.randf() * TAU, "", 1.0, false)
	var sb := StaticBody3D.new(); sb.collision_layer = 1; sb.collision_mask = 0
	var cs := CollisionShape3D.new(); var cy := CylinderShape3D.new(); cy.radius = 0.29; cy.height = 0.88; cs.shape = cy; cs.position.y = 0.44
	sb.add_child(cs); o.add_child(sb); sb.add_to_group("barrel"); sb.add_to_group("nav"); barrels.append(sb)
	sb.set_meta("hp", 60.0)

func ramp_stairs(m: String, a: Vector3, b: Vector3, width: float) -> void:
	# a unten, b oben – sichtbare Stufen + Rampenkollision
	var flat := Vector3(b.x - a.x, 0, b.z - a.z); var L := flat.length(); var d := flat / L; var H := b.y - a.y
	var n := ceili(H / 0.19); var ry := atan2(-d.z, d.x)
	for i in n:
		var c := a + d * (L * (i + 0.5) / n) + Vector3.UP * (H * (i + 1) / n - 0.03)
		box(m, c, Vector3(L / n + 0.05, 0.06, width), ry, false, 0.008)
	var sd := Vector3(-d.z, 0, d.x)
	var pitch := atan2(H, L); var len := sqrt(L * L + H * H)
	var bas := Basis(Vector3.UP, ry) * Basis(Vector3.BACK, pitch)
	for s in [-1.0, 1.0]:
		var c: Vector3 = (a + b) * 0.5 + sd * s * (width / 2 + 0.03) - Vector3.UP * 0.05
		box_mesh(_st("yellow", c), Transform3D(bas, c), Vector3(len, 0.28, 0.05), 0.01)
		box_mesh(_st("yellow", c), Transform3D(bas, c + Vector3.UP * 1.0), Vector3(len, 0.05, 0.05), 0.01)
		for t in 5: box("yellow", a.lerp(b, (t + 0.5) / 5.0) + sd * s * (width / 2 + 0.03) + Vector3.UP * 0.45, Vector3(0.04, 1.0, 0.04), ry, false, 0.006)
		collider(Transform3D(bas, c + Vector3.UP * 0.5), Vector3(len, 1.0, 0.05))
	collider(Transform3D(bas, (a + b) * 0.5 - bas.y * 0.1), Vector3(len + 0.1, 0.2, width))

func railing(a: Vector3, b: Vector3) -> void:
	var d := b - a; var L := d.length(); var ry := atan2(-d.z, d.x); var c := (a + b) * 0.5
	for y in [0.55, 1.05]: tube("yellow", a + Vector3.UP * y, b + Vector3.UP * y, 0.026)
	box("yellow", c + Vector3.UP * 0.08, Vector3(L, 0.14, 0.03), ry, false, 0.005)
	var n := maxi(1, roundi(L / 1.6))
	for i in n + 1: var q := a.lerp(b, float(i) / n); tube("yellow", q, q + Vector3.UP * 1.05, 0.026); _ball("yellow", q + Vector3.UP * 1.05, 0.032)
	collider(Transform3D(Basis(Vector3.UP, ry), c + Vector3.UP * 0.53), Vector3(L, 1.06, 0.06))

## Glattes Rohr von a nach b. r2: zweiter Radius, cap: Enden schließen.
func tube(m: String, a: Vector3, b: Vector3, r: float, r2 := -1.0, cap := false, sides := 12) -> void:
	if r2 < 0.0: r2 = r
	var s := _st(m, (a + b) * 0.5); var d := (b - a).normalized(); var u := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized(); var v := d.cross(u)
	for i in sides:
		var a0 := TAU * i / sides; var a1 := TAU * (i + 1) / sides; var n0 := u * cos(a0) + v * sin(a0); var n1 := u * cos(a1) + v * sin(a1)
		quad(s, a + n0 * r, a + n1 * r, b + n1 * r2, b + n0 * r2, n0, n1, n1, n0, Color(0, 0, 0))
		if cap:
			quad(s, a, a + n1 * r, a + n0 * r, a, -d, -d, -d, -d, Color(0.3, 0, 0)); quad(s, b, b + n0 * r2, b + n1 * r2, b, d, d, d, d, Color(0.3, 0, 0))
func _ball(m: String, c: Vector3, r: float, sq := 1.0) -> void:
	var s := _st(m, c)
	for j in 6:
		for i in 12:
			var P := func(x: int, y: int) -> Vector3: var t := PI * y / 6.0; var p := TAU * x / 12.0; return Vector3(sin(t) * cos(p), cos(t), sin(t) * sin(p))
			var q := [P.call(i, j), P.call(i + 1, j), P.call(i + 1, j + 1), P.call(i, j + 1)]; var k := Vector3(1, sq, 1)
			quad(s, c + q[0] * r * k, c + q[1] * r * k, c + q[2] * r * k, c + q[3] * r * k, q[0], q[1], q[2], q[3], Color(0, 0, 0))
## Rohrzug mit runden Bögen
func pipe(m: String, pts: Array, r: float) -> void:
	for i in pts.size() - 1:
		tube(m, pts[i], pts[i + 1], r); if i > 0: _ball(m, pts[i], r * 1.18)
		var L: float = pts[i].distance_to(pts[i + 1]); var n := floori(L / 2.4)
		for k in n: var c: Vector3 = pts[i].lerp(pts[i + 1], (k + 0.5) / n); var d: Vector3 = (pts[i + 1] - pts[i]).normalized() * 0.03; tube(m, c - d, c + d, r * 1.25, -1, true)
## Durchhängendes Kabel
func cable(a: Vector3, b: Vector3, sag: float, r := 0.014) -> void:
	var o := a
	for i in range(1, 13): var t := i / 12.0; var p := a.lerp(b, t) - Vector3.UP * sag * 4.0 * t * (1.0 - t); tube("rubber", o, p, r, -1, false, 5); o = p
## Drehkörper: Profil aus [Radius, Höhe] von unten nach oben
func lathe(m: String, c: Vector3, pr: Array, sides := 24, squash := 1.0) -> void:
	var s := _st(m, c)
	for i in pr.size() - 1:
		var d := Vector2(pr[i + 1][0] - pr[i][0], pr[i + 1][1] - pr[i][1]).normalized(); var nr := d.y; var ny := -d.x
		for k in sides:
			var a0 := TAU * k / sides; var a1 := TAU * (k + 1) / sides; var u0 := Vector3(cos(a0), 0, sin(a0) * squash); var u1 := Vector3(cos(a1), 0, sin(a1) * squash)
			var n0 := (u0 * nr + Vector3.UP * ny).normalized(); var n1 := (u1 * nr + Vector3.UP * ny).normalized()
			quad(s, c + u0 * pr[i][0] + Vector3.UP * pr[i][1], c + u1 * pr[i][0] + Vector3.UP * pr[i][1], c + u1 * pr[i + 1][0] + Vector3.UP * pr[i + 1][1], c + u0 * pr[i + 1][0] + Vector3.UP * pr[i + 1][1], n0, n1, n1, n0, Color(0, 0, 0))
## Doppelseitige Stoffbahn zwischen vier Ecken, hängt in der Mitte durch
func cloth(ms: Array, a: Vector3, b: Vector3, c: Vector3, d: Vector3, sag := 0.3, nu := 8, nv := 6) -> void:
	var P := func(u: float, v: float) -> Vector3: return a.lerp(b, u).lerp(d.lerp(c, u), v) - Vector3.UP * sag * 4.0 * (u * (1 - u) * 0.6 + v * (1 - v) * 0.4)
	for i in nu:
		for j in nv:
			var q := [P.call(float(i) / nu, float(j) / nv), P.call(float(i + 1) / nu, float(j) / nv), P.call(float(i + 1) / nu, float(j + 1) / nv), P.call(float(i) / nu, float(j + 1) / nv)]
			var n: Vector3 = (q[1] - q[0]).cross(q[3] - q[0]).normalized(); var s := _st(ms[i % ms.size()], a)
			quad(s, q[0], q[1], q[2], q[3], n, n, n, n, Color(0, 0, 0)); quad(s, q[0] - n * 0.01, q[3] - n * 0.01, q[2] - n * 0.01, q[1] - n * 0.01, -n, -n, -n, -n, Color(0, 0, 0))
func sign_(p: Vector3, ry: float, size: Vector2, txt: String, bg: Color, fg: Color, fs := 64) -> void:
	var n := Node3D.new(); add_child(n); n.position = p; n.rotation.y = ry
	var m := MeshInstance3D.new(); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); box_mesh(st, Transform3D(), Vector3(size.x, size.y, 0.03), 0.008); m.mesh = st.commit()
	var mt := StandardMaterial3D.new(); mt.albedo_color = bg; mt.roughness = 0.5; mt.metallic = 0.1; m.material_override = mt; m.visibility_range_end = 70; n.add_child(m)
	var l := Label3D.new(); l.text = txt; l.font = preload("res://assets/font/BarlowCondensed-Bold.ttf"); l.font_size = fs; l.pixel_size = 0.004; l.outline_size = 0; l.modulate = fg; l.shaded = true; l.double_sided = false; l.position.z = 0.018; l.line_spacing = -8; l.visibility_range_end = 50; n.add_child(l)

## Kleinteile, die nur dem Bild dienen: Rohre, Kabel, Rinnen, Schilder, Heizkörper, Leisten.
func _detail() -> void:
	var gen := RandomNumberGenerator.new(); gen.seed = 21
	# Lagerhalle außen (x -12, z ±19): Regenrinne, Fallrohre, Leitungen
	for z in [-19.0, 19.0]:
		var o := signf(z) * 0.32
		pipe("steel", [Vector3(-34, 7.35, z + o), Vector3(-12, 7.35, z + o)], 0.075)
		for x in [-33.4, -23.0, -12.6]: pipe("steel", [Vector3(x, 7.35, z + o), Vector3(x, 0.25, z + o), Vector3(x, 0.12, z + o * 1.9)], 0.055)
	pipe("steel", [Vector3(-11.62, 7.35, -19), Vector3(-11.62, 7.35, 19)], 0.075)
	for z in [-17.6, -5.6, 5.6, 17.6]: pipe("steel", [Vector3(-11.68, 7.35, z), Vector3(-11.68, 0.25, z), Vector3(-11.45, 0.12, z)], 0.055)
	for z in [-9.8, 9.8]:
		box("steel", Vector3(-11.72, 3.9, z), Vector3(0.18, 0.5, 0.4), 0, false, 0.02); pipe("rubber", [Vector3(-11.74, 4.1, z), Vector3(-11.74, 4.35, z), Vector3(-11.74, 4.35, z * 1.7)], 0.022)
	# Halle innen: Kabeltrassen und Sprinklerleitung
	for x in [-32.6, -13.2]: box("steel", Vector3(x, 5.2, 0), Vector3(0.34, 0.03, 37.4), 0, false, 0.005); for k in 5: pipe("rubber", [Vector3(x - 0.12 + k * 0.06, 5.24, -18.6), Vector3(x - 0.12 + k * 0.06, 5.24, 18.6)], 0.018)
	pipe("redsteel", [Vector3(-23, 6.35, -18.7), Vector3(-23, 6.35, 18.7)], 0.05)
	for k in 7: pipe("redsteel", [Vector3(-23, 6.35, -16 + k * 5.4), Vector3(-23, 6.05, -16 + k * 5.4)], 0.025)
	# Backsteinhaus: Fallrohre, Rinne, Leitungen
	pipe("steel", [Vector3(17.68, 6.95, -13), Vector3(17.68, 6.95, 13)], 0.07)
	for z in [-12.6, -1.75, 12.6]: pipe("steel", [Vector3(17.7, 6.95, z), Vector3(17.7, 0.25, z), Vector3(17.45, 0.12, z)], 0.05)
	for z in [-5.0, 9.2]: pipe("rubber", [Vector3(17.76, 0.9, z), Vector3(17.76, 3.2, z), Vector3(17.76, 3.2, z - 2.6)], 0.02); box("steel", Vector3(17.72, 0.95, z), Vector3(0.14, 0.42, 0.3), 0, false, 0.02)
	for s in [-1.0, 1.0]:
		for x in [18.6, 32.4]: pipe("steel", [Vector3(x, 7.0, s * 13.3), Vector3(x, 0.25, s * 13.3), Vector3(x, 0.12, s * 13.6)], 0.05)
	# Dachaufbauten
	for q in [Vector3(22, 7.25, -8), Vector3(27, 7.25, 4), Vector3(21, 7.25, 7)]: box("steel", q + Vector3(0, 0.45, 0), Vector3(1.6, 0.9, 1.1), 0.1, false, 0.05); tube("steel", q + Vector3(0.3, 0.9, 0), q + Vector3(0.3, 1.05, 0), 0.34, -1, true, 20)
	for q in [Vector3(30, 7.2, -9), Vector3(24, 7.2, 10)]: tube("steel", q, q + Vector3(0, 3.6, 0), 0.03); for k in 4: tube("steel", q + Vector3(-0.6 + k * 0.1, 2.2 + k * 0.35, 0), q + Vector3(0.6 - k * 0.1, 2.2 + k * 0.35, 0), 0.012, -1, false, 6)
	# Büro innen: Sockelleisten, Heizkörper, Deckenkanäle, Pinnwände
	for y in [0.05, 3.51]:
		for z in [-5.2, 5.2]:
			for q in [[18.25, 21.65], [23.55, 27.4]]: box("steel", Vector3((q[0] + q[1]) / 2, y + 0.06, z), Vector3(q[1] - q[0], 0.12, 0.215), 0, false, 0.008)
		for z in [-10.0, -5.35 + 0.0, 5.3, 10.0]:
			if absf(z) < 6: continue
			for k in 9: box("white", Vector3(18.29, y + 0.46, z - 0.4 + k * 0.1), Vector3(0.10, 0.6, 0.075), 0, false, 0.03)
			pipe("white", [Vector3(18.27, y + 0.22, z - 0.45), Vector3(18.27, y + 0.22, z + 0.62), Vector3(18.27, y + 0.02, z + 0.62)], 0.014)
		pipe("steel", [Vector3(19.2, y + 3.12, -12.6), Vector3(19.2, y + 3.12, 12.6)], 0.09)
		pipe("rubber", [Vector3(19.5, y + 3.18, -12.6), Vector3(19.5, y + 3.18, 12.6)], 0.022)
	for q in [[Vector3(25.6, 1.6, -5.09), 0.0], [Vector3(20.0, 5.1, 5.09), PI]]: box("ply", q[0], Vector3(1.5, 0.95, 0.03), 0, false, 0.008); for k in 7: sign_(q[0] + Basis(Vector3.UP, q[1]) * Vector3(-0.6 + (k % 4) * 0.36, 0.2 - (k / 4) * 0.42, 0.02), q[1], Vector2(0.2, 0.28), "", Color(0.75, 0.74, 0.68), Color.BLACK)
	# Außenmauer: Leitungen, Leuchten, Schilder
	for s in [-1.0, 1.0]:
		pipe("steel", [Vector3(-36.5, 3.3, s * 45.62), Vector3(36.5, 3.3, s * 45.62)], 0.045); pipe("rubber", [Vector3(-36.5, 3.5, s * 45.7), Vector3(36.5, 3.5, s * 45.7)], 0.02)
		var ry: float = PI if s > 0 else 0.0
		for x in [-15.2, 10.8]: sign_(Vector3(x, 2.2, s * 45.74), ry, Vector2(0.95, 0.62), "BETRIEBSGELÄNDE\nZUTRITT VERBOTEN", Color(0.72, 0.60, 0.08), Color(0.03, 0.03, 0.03), 34)
		sign_(Vector3(-9.6 * s, 2.9, s * 45.72), ry, Vector2(2.6, 0.8), "TOR %d" % (1 if s > 0 else 2), Color(0.05, 0.13, 0.26), Color(0.9, 0.9, 0.88), 150)
	for q in [["HALLE 1", Vector3(-11.70, 5.0, 0.0), PI / 2, Vector2(2.9, 0.85)], ["VERWALTUNG", Vector3(17.72, 3.05, 0.0), -PI / 2, Vector2(2.7, 0.55)]]: sign_(q[1], q[2], q[3], q[0], Color(0.05, 0.13, 0.26), Color(0.9, 0.9, 0.88), 150 if q[0] == "HALLE 1" else 100)
	for q in [[Vector3(-11.79, 1.9, 2.95), PI / 2], [Vector3(17.77, 1.9, 1.85), -PI / 2]]: sign_(q[0], q[1], Vector2(0.42, 0.42), "HELM\nPFLICHT", Color(0.04, 0.17, 0.42), Color.WHITE, 36)
	sign_(Vector3(-11.79, 2.0, -3.0), PI / 2, Vector2(0.55, 0.42), "HOCH-\nSPANNUNG", Color(0.8, 0.62, 0.05), Color.BLACK, 34)
	# Rammschutz an den Toren
	for q in [Vector3(-11.4, 0, 2.85), Vector3(-11.4, 0, -2.85), Vector3(17.35, 0, 1.75), Vector3(17.35, 0, -1.35)]:
		tube("yellow", q, q + Vector3.UP * 0.95, 0.085, -1, false, 18); _ball("yellow", q + Vector3.UP * 0.95, 0.085, 0.6); tube("rubber", q + Vector3.UP * 0.62, q + Vector3.UP * 0.78, 0.0865, -1, false, 18)
	# Freileitungen über dem Hof
	for q in [[Vector3(-11.8, 7.2, 14), Vector3(17.8, 7.0, 11), 1.3], [Vector3(-11.8, 7.2, 13.7), Vector3(17.8, 7.0, 10.7), 1.5], [Vector3(-11.8, 7.2, -9), Vector3(17.8, 7.0, -12), 1.2], [Vector3(-9.5, 6.1, 28), Vector3(-11.8, 7.3, 18.5), 0.5], [Vector3(9.5, 6.1, -28), Vector3(18.2, 7.1, -13), 0.8]]: cable(q[0], q[1], q[2])

# ---------------------------------------------------------------- Karte
func _ground() -> void:
	for gx in range(-3, 3):
		for gz in range(-3, 3):
			var c := Vector3(gx * 20 + 10, 0, gz * 20 + 10)
			var s := _st("asphalt", c)
			var n := Vector3.UP
			quad(s, c + Vector3(-10, 0, -10), c + Vector3(10, 0, -10), c + Vector3(10, 0, 10), c + Vector3(-10, 0, 10), n, n, n, n, Color(0, 0, 0))
	collider(Transform3D(Basis(), Vector3(0, -0.5, 0)), Vector3(140, 1, 140))
	# Markierungen
	for z in range(-44, 45, 4):
		box("lineW", Vector3(1.5, 0.004, z), Vector3(0.14, 0.006, 2.2), 0, false, 0.001)
	for x in [-10.2, 13.0]: box("lineY", Vector3(x, 0.004, 0), Vector3(0.12, 0.006, 86), 0, false, 0.001)
	for s in [-1, 1]:
		for i in 8: box("lineW", Vector3(-28 + i * 2.7, 0.004, s * 39.5), Vector3(0.1, 0.006, 5), 0, false, 0.001)
		for i in 9: box("lineY", Vector3(-1.5 + i * 0.75, 0.004, s * 23), Vector3(0.22, 0.006, 2.4), 0.7, false, 0.001)
	for p in [Vector3(4, 0.0, 17), Vector3(-5, 0.0, -25), Vector3(7, 0, -8)]: prop("water_manhole_cover", p + Vector3(0, -0.012, 0), rng.randf(), "", 1.0, false)

func _perimeter() -> void:
	for s in [-1.0, 1.0]:
		wall("concrete", Vector3(-HX, 0, s * HZ), Vector3(HX, 0, s * HZ), 4.2, 0.4)
		wall("concrete", Vector3(s * HX, 0, -HZ), Vector3(s * HX, 0, HZ), 4.2, 0.4)
		collider(Transform3D(Basis(), Vector3(0, 12, s * HZ)), Vector3(2 * HX, 20, 0.4))
		collider(Transform3D(Basis(), Vector3(s * HX, 12, 0)), Vector3(0.4, 20, 2 * HZ))
		var i := -HX + 2.0
		while i < HX:
			box("concrete2", Vector3(i, 2.2, s * (HZ - 0.25)), Vector3(0.5, 4.4, 0.35), 0, false, 0.03); i += 5.2
		i = -HZ + 2.0
		while i < HZ:
			box("concrete2", Vector3(s * (HX - 0.25), 2.2, i), Vector3(0.35, 4.4, 0.5), 0, false, 0.03); i += 5.2
		box("concrete2", Vector3(0, 4.28, s * HZ), Vector3(2 * HX, 0.18, 0.6), 0, false)
		box("concrete2", Vector3(s * HX, 4.28, 0), Vector3(0.6, 0.18, 2 * HZ), 0, false)

func _warehouse() -> void:
	# Lagerhalle West: x -34..-12, z -19..19, H 8
	var x0 := -34.0; var x1 := -12.0; var z0 := -19.0; var z1 := 19.0; var H := 7.6
	box("floor", Vector3((x0 + x1) / 2, 0.02, 0), Vector3(x1 - x0, 0.06, z1 - z0), 0, false, 0.01)
	wall("concrete", Vector3(x1, 0, z0), Vector3(x1, 0, z1), H, 0.36, [[4.0, 8.4, 0, 3.6], [16.5, 21.5, 0, 4.2], [29.6, 34.0, 0, 3.6], [10.0, 14.0, 1.15, 2.6], [24.0, 28.0, 1.15, 2.6], [10, 14, 4.6, 6.4], [24, 28, 4.6, 6.4]], "sheet2", 3.0)
	wall("concrete", Vector3(x0, 0, z0), Vector3(x0, 0, z1), H, 0.36, [[3, 9, 5.0, 6.6], [13, 25, 5.0, 6.6], [29, 35, 5.0, 6.6]], "sheet2", 3.0)
	wall("concrete", Vector3(x0, 0, z0), Vector3(x1, 0, z0), H, 0.36, [[4.0, 9.0, 0, 4.0], [14.5, 16.3, 0, 2.4], [13, 20, 4.8, 6.4]], "sheet2", 3.0)
	wall("concrete", Vector3(x0, 0, z1), Vector3(x1, 0, z1), H, 0.36, [[4.0, 9.0, 0, 4.0], [14.5, 16.3, 0, 2.4], [13, 20, 4.8, 6.4]], "sheet2", 3.0)
	# Stahltragwerk
	for i in 7:
		var z := z0 + 0.6 + i * (z1 - z0 - 1.2) / 6.0
		for x in [x0 + 0.45, x1 - 0.45]:
			box("steel", Vector3(x, H / 2, z), Vector3(0.10, H, 0.34), 0, false); box("steel", Vector3(x, H / 2, z - 0.17), Vector3(0.32, H, 0.04), 0, false); box("steel", Vector3(x, H / 2, z + 0.17), Vector3(0.32, H, 0.04), 0, true)
		box("steel", Vector3((x0 + x1) / 2, H - 0.12, z), Vector3(x1 - x0, 0.24, 0.16), 0, false)
		box("steel", Vector3((x0 + x1) / 2, H - 1.0, z), Vector3(x1 - x0, 0.12, 0.12), 0, false)
		for j in 11:
			var x := x0 + 1 + j * 2.0
			box_mesh(_st("steel", Vector3(x, H, z)), Transform3D(Basis(Vector3.BACK, 0.72 * (1 if j % 2 else -1)), Vector3(x + 0.0, H - 0.55, z)), Vector3(1.3, 0.07, 0.07), 0.01)
	# Dach mit Oberlichtern
	var skl := [[-13.5, -9.5], [-2.0, 2.0], [9.5, 13.5]]
	var zc := [z0 - 0.4]
	for q in skl: zc.append(q[0]); zc.append(q[1])
	zc.append(z1 + 0.4)
	for i in range(0, zc.size(), 2):
		box("roof", Vector3((x0 + x1) / 2, H + 0.1, (zc[i] + zc[i + 1]) / 2), Vector3(x1 - x0 + 0.8, 0.14, zc[i + 1] - zc[i]), 0, true, 0.01)
		occluder(Vector3((x0 + x1) / 2, H + 0.1, (zc[i] + zc[i + 1]) / 2), Vector3(x1 - x0, 0.1, zc[i + 1] - zc[i]))
	for q in skl:
		for r in [[x0 - 0.4, -30.0], [-26.0, -20.0], [-16.0, x1 + 0.4]]:
			box("roof", Vector3((r[0] + r[1]) / 2, H + 0.1, (q[0] + q[1]) / 2), Vector3(r[1] - r[0], 0.14, q[1] - q[0]), 0, true, 0.01)
		for x in [-30.0, -28.0, -26.0, -20.0, -18.0, -16.0]: box("steel", Vector3(x, H + 0.12, (q[0] + q[1]) / 2), Vector3(0.08, 0.16, q[1] - q[0]), 0, false)
		for z in [q[0], (q[0] + q[1]) / 2, q[1]]:
			box("steel", Vector3(-28, H + 0.12, z), Vector3(4, 0.14, 0.08), 0, false); box("steel", Vector3(-18, H + 0.12, z), Vector3(4, 0.14, 0.08), 0, false)
	# Galerie West
	var gy := 3.4
	box("grate", Vector3(-32.0, gy - 0.05, 0), Vector3(3.6, 0.1, 30), 0, true, 0.01)
	for i in 7:
		var z := -14.6 + i * 4.87
		box("steel", Vector3(-30.3, gy / 2 - 0.05, z), Vector3(0.18, gy - 0.1, 0.18), 0, true); box("steel", Vector3(-32, gy - 0.2, z), Vector3(3.6, 0.2, 0.12), 0, false)
	box("steel", Vector3(-30.25, gy - 0.18, 0), Vector3(0.12, 0.24, 30), 0, false)
	railing(Vector3(-30.22, gy, -14.9), Vector3(-30.22, gy, -1.4)); railing(Vector3(-30.22, gy, 1.4), Vector3(-30.22, gy, 14.9))
	ramp_stairs("grate", Vector3(-32.6, 0.04, 20.0 - 0.0 - 0.0 - 0.2 - 0.6), Vector3(-32.6, gy, 15.0), 1.7) if false else null
	ramp_stairs("grate", Vector3(-24.4, 0.05, 0), Vector3(-30.2, gy, 0), 2.2)
	railing(Vector3(-33.8, gy, 14.97), Vector3(-32.4, gy, 14.97)); railing(Vector3(-33.8, gy, -14.97), Vector3(-32.4, gy, -14.97))
	ramp_stairs("grate", Vector3(-25.0, 0.05, 14.0), Vector3(-30.2, gy, 14.0), 1.5) if false else null
	# Abgang Nord/Süd von der Galerie
	ramp_stairs("grate", Vector3(-31.3, 0.05, 18.6), Vector3(-31.3, gy, 14.98), 1.7)
	ramp_stairs("grate", Vector3(-31.3, 0.05, -18.6), Vector3(-31.3, gy, -14.98), 1.7)
	# Einbauten
	for s in [-1.0, 1.0]:
		for i in 3: _shelf(Vector3(-22.5 + i * 3.6, 0.05, s * 9.6), 0.0)
	container(Vector3(-16.6, 0.05, 4.6), PI / 2, "open", 1); container(Vector3(-27.6, 0.05, -8.0), 0, "half", 2); container(Vector3(-27.4, 0.05, 8.6), 0, "closed", 5)
	box("concrete2", Vector3(-20, 0.55, 0), Vector3(3.2, 1.1, 1.4), 0, true, 0.04)
	prop("overhead_crane", Vector3(-22.5, 6.6, 3.5), 0, "", 1.0, false)

func _shelf(p: Vector3, ry: float) -> void:
	var X := Transform3D(Basis(Vector3.UP, ry), p)
	for sx in [-1.0, 1.0]:
		for sz in [-1.35, 1.35]: box("yellow", X * Vector3(sx * 0.5, 1.5, sz), Vector3(0.08, 3.0, 0.08), ry, false, 0.01)
	for y in [0.18, 1.35, 2.5]:
		box("ply", X * Vector3(0, y, 0), Vector3(1.05, 0.05, 2.75), ry, false, 0.008)
		for sx in [-1.0, 1.0]: box("redsteel", X * Vector3(sx * 0.5, y - 0.05, 0), Vector3(0.05, 0.12, 2.75), ry, false, 0.01)
		for k in 3:
			var q := X * Vector3(rng.randf_range(-0.12, 0.12), y + 0.03, -0.9 + k * 0.9)
			match rng.randi() % 5:
				0: prop("cardboard_box_01", q, rng.randf_range(-0.3, 0.3), "", 1.25, false)
				1: prop("wooden_crate_02", q + Vector3(0, 0, 0), PI / 2, "", 0.75, false)
				2: prop("plastic_crate_02", q, rng.randf_range(-0.2, 0.2), "", 1.3, false)
				3: prop("industrial_pastic_container", q, PI / 2 + rng.randf_range(-0.2, 0.2), "", 1.0, false)
				4: prop("metal_jerrycan_green", q, rng.randf() * 3, "", 1.0, false)
	collider(X * Transform3D(Basis(), Vector3(0, 1.45, 0)), Vector3(1.0, 2.9, 2.75))

func _office() -> void:
	# Backsteingebäude Ost: x 18..33, z -13..13, zwei Etagen
	var x0 := 18.0; var x1 := 33.0; var z0 := -13.0; var z1 := 13.0; var F := 3.5; var H := 7.2
	box("floor", Vector3(25.5, 0.02, 0), Vector3(15, 0.06, 26), 0, false, 0.01)
	var win := []
	for z in [2.0, 6.6, 17.2, 21.8]: win.append([z, z + 2.2, 1.05, 2.5])
	for z in [2.0, 6.6, 11.9, 17.2, 21.8]: win.append([z, z + 2.2, F + 1.0, F + 2.5])
	win.append([11.6, 14.4, 0.0, 2.6])
	wall("brick", Vector3(x0, 0, z0), Vector3(x0, 0, z1), H, 0.4, win)
	wall("brick", Vector3(x1, 0, z0), Vector3(x1, 0, z1), H, 0.4, [[11.5, 14.5, 0, 2.6], [3, 6, F + 1, F + 2.5], [20, 23, F + 1, F + 2.5]])
	for s in [z0, z1]:
		wall("brick", Vector3(x0, 0, s), Vector3(x1, 0, s), H, 0.4, [[2.0, 4.2, 0, 2.5], [7, 9.4, 1.05, 2.5], [2.2, 5.0, F + 1.0, F + 2.5], [9, 12, F + 1.0, F + 2.5]])
	# Zwischendecke mit Treppenauge x 28..32.8, z -6..-1.5 und 1.5..6
	var cy := F - 0.1
	box("concrete2", Vector3(22.9, cy, 0), Vector3(9.4, 0.22, 25.6), 0, true, 0.02)
	box("concrete2", Vector3(30.2, cy, 0), Vector3(5.2, 0.22, 3.4), 0, true, 0.02)
	for s in [-1.0, 1.0]:
		box("concrete2", Vector3(30.2, cy, s * 10.2), Vector3(5.2, 0.22, 5.2), 0, true, 0.02)
		box("concrete2", Vector3(32.2, cy, s * 4.65), Vector3(1.2, 0.22, 5.9), 0, true, 0.02)
		ramp_stairs("concrete2", Vector3(29.6, 0.05, s * 8.2), Vector3(29.6, F, s * 1.75), 1.7)
		railing(Vector3(31.55, F, s * 1.8), Vector3(31.55, F, s * 7.6)); railing(Vector3(27.65, F, s * 1.8), Vector3(27.65, F, s * 7.6)); railing(Vector3(27.7, F, s * 7.6), Vector3(31.5, F, s * 7.6))
	box("roof", Vector3(25.5, H + 0.05, 0), Vector3(15.8, 0.2, 26.8), 0, true, 0.02); occluder(Vector3(25.5, H + 0.05, 0), Vector3(15.4, 0.15, 26.4))
	box("concrete2", Vector3(x0 - 0.1, H + 0.3, 0), Vector3(0.5, 0.5, 27), 0, false, 0.03)
	box("concrete2", Vector3(x0 - 0.06, F - 0.05, 0), Vector3(0.5, 0.22, 26.3), 0, false, 0.02)
	# Innenwände
	for y in [0.0, F]:
		wall("white", Vector3(18.2, y, -5.2), Vector3(27.4, y, -5.2), 3.3, 0.18, [[3.5, 5.3, 0, 2.3]])
		wall("white", Vector3(18.2, y, 5.2), Vector3(27.4, y, 5.2), 3.3, 0.18, [[3.5, 5.3, 0, 2.3]])
	for q in [[20.6, 0.05, -9.0, 0.3], [24.6, 0.05, 9.2, 1.6], [21.0, F + 0.01, 9.0, 0.1], [23.5, F + 0.01, -9.4, 1.5], [22.0, F + 0.01, 0.4, 0.0]]:
		prop("metal_office_desk", Vector3(q[0], q[1], q[2]), q[3])
	for q in [[19.0, 0.05, 11.8], [26.6, F + 0.01, -11.8], [19.2, F + 0.01, 3.9]]: prop("utility_box_02", Vector3(q[0], q[1], q[2]), 0)
	prop("cardboard_box_01", Vector3(25.8, F + 0.01, 8.9), 0.4, "", 1.3); prop("cardboard_box_01", Vector3(26.2, F + 0.01, 8.2), 1.0, "", 1.1); prop("metal_tool_chest", Vector3(24.9, 0.86, 9.2), 0.2, "", 1.0, false)
	prop("industrial_storage_cart", Vector3(25.2, 0.05, 0.2), 0.3); prop("hand_truck", Vector3(26.9, 0.05, -5.8), 2.8, "", 1.0, false)
	for z in [-10.4, -4.0, 4.0, 10.4]: prop("exterior_aircon_unit", Vector3(x0 - 0.22, 3.95 if absf(z) > 5 else 6.4, z), -PI / 2, "exterior_aircon_unit_rusted", 1.0, false)
	for z in [-7.4, 7.4]: prop("street_lamp_02", Vector3(x0 - 0.2, 3.1, z + 0.0), -PI / 2, "", 0.8, false)

func _yard() -> void:
	var C := func(x, y, z, ry, k = "closed", c = -1): container(Vector3(x, y, z), ry, k, c)
	# Mitte – punktsymmetrisch
	for s in [1.0, -1.0]:
		var R: float = 0.0 if s > 0 else PI
		C.call(3.6 * s, 0, 5.2 * s, PI / 2 + R, "open", 0 if s > 0 else 1)
		C.call(3.6 * s, 2.6, 5.2 * s, PI / 2 + 0.05, "closed", 4 if s > 0 else 7)
		C.call(-4.6 * s, 0, 10.5 * s, 0.0, "closed", 3 if s > 0 else 2)
		C.call(-7.1 * s, 0, 10.5 * s, 0.0, "closed", 6 if s > 0 else 0)
		C.call(-5.8 * s, 2.6, 10.2 * s, 0.06, "closed", 5 if s > 0 else 1)
		C.call(9.8 * s, 0, 13.5 * s, 0.0, "half", 2 if s > 0 else 3)
		C.call(3.0 * s, 0, 17.6 * s, PI / 2, "closed", 1 if s > 0 else 6)
		C.call(-6.6 * s, 0, 24.6 * s, PI / 2 + 0.12, "open", 4 if s > 0 else 5)
		C.call(8.6 * s, 0, 25.5 * s, 0.35, "closed", 7 if s > 0 else 2)
		C.call(20.5 * s, 0, 24.0 * s, PI / 2, "closed", 0 if s > 0 else 3); C.call(20.5 * s, 2.6, 24.2 * s, PI / 2 + 0.03, "closed", 3 if s > 0 else 4)
		C.call(27.0 * s, 0, 24.0 * s, PI / 2, "closed", 5 if s > 0 else 1)
		C.call(28.5 * s, 0, 31.0 * s, 0, "open", 2 if s > 0 else 0)
		C.call(-22.0 * s, 0, 27.0 * s, PI / 2, "closed", 6 if s > 0 else 7); C.call(-28.6 * s, 0, 27.2 * s, PI / 2, "closed", 1 if s > 0 else 5); C.call(-25.0 * s, 2.6, 27.0 * s, PI / 2, "closed", 2 if s > 0 else 3)
		C.call(-14.0 * s, 0, 33.0 * s, 0.0, "closed", 5 if s > 0 else 6)
		C.call(14.5 * s, 0, 35.5 * s, PI / 2, "closed", 3 if s > 0 else 4)
	# Rand
	for z in [-32.0, -25.6]: C.call(-36.4, 0, z, 0.0); C.call(-36.4, 2.6, z, 0.0)
	for z in [32.0, 25.6]: C.call(36.4, 0, z, 0.0); C.call(36.4, 2.6, z, 0.0)

func _props() -> void:
	for s in [1.0, -1.0]:
		var R: float = 0.0 if s > 0 else PI
		var P := func(n, x, y, z, ry, sc = 1.0, col = true): return prop(n, Vector3(x * s, y, z * s), ry + R, "", sc, col)
		for q in [[-0.8, 13.0, 0.1], [0.9, 13.1, -0.06], [-1.6, 21.0, 0.4], [0.2, 20.6, 0.1], [12.8, 20.0, 1.5], [12.9, 21.8, 1.62], [5.4, 31.0, 0.2], [7.2, 31.2, -0.1], [-9.0, 31.0, 0.3], [-10.6, 5.6, 1.6], [16.0, 17.2, 0.9]]:
			P.call("concrete_road_barrier" if rng.randf() < 0.5 else "concrete_road_barrier_02", q[0], 0, q[1], q[2], 1.15)
		P.call("covered_car", 2.6, 0, 26.0, 0.5); P.call("covered_car", -20.0, 0, 39.5, 0.05); P.call("covered_car", -14.6, 0, 39.3, 0.0); P.call("covered_car", 22.5, 0, 38.0, 1.2)
		for q in [[-2.4, 7.6], [11.8, 9.6], [16.6, -10.8], [-11.0, 18.0], [-13.4, 24.0], [24.0, 27.4], [-1.6, 32.0]]:
			P.call("wooden_military_crate", q[0], 0, q[1], rng.randf_range(-0.5, 0.5), 1.35)
		for q in [[-2.5, 0.60, 7.6], [11.8, 0.6, 9.65], [16.6, 0.6, -10.8]]: P.call("old_military_crate", q[0], q[1], q[2], rng.randf_range(-0.2, 0.2), 1.0, false)
		for q in [[7.6, 9.9], [15.9, 14.2], [-10.9, 13.0], [-3.4, 26.8], [11.2, 28.9], [-18.0, 24.6], [30.5, 27.2]]:
			P.call("barrel_03" if rng.randf() < 0.6 else "Barrel_02", q[0], 0, q[1], rng.randf() * 6); P.call("barrel_03", q[0] + 0.66, 0, q[1] + 0.12, rng.randf() * 6)
		for q in [[6.9, 8.2], [-9.2, 14.6], [12.3, 25.4], [-16.5, 11.0], [0.4, 28.5], [-12.6, 29.0], [21.0, 20.6]]: barrel(Vector3(q[0] * s, 0.0 if absf(q[0]) < 15.9 else 0.05 if q[0] < 0 and s > 0 else 0.0, q[1] * s))
		P.call("portable_generator", 13.8, 0, 7.6, 0.6); P.call("utility_box_01", 17.3, 0, 9.4, PI / 2); P.call("utility_box_02", 17.3, 0, -8.6, PI / 2 )
		P.call("metal_trash_can", 16.8, 0, 11.9, 0.4); P.call("trashbag", 17.0, 0, 12.7, 1.0, 1.2, false); P.call("trashbag", 16.5, 0, 13.1, 2.4, 1.0, false); P.call("trashbag", -8.8, 0, 6.6, 2.4, 1.1, false)
		P.call("old_tyre", -10.6, 0.08, 22.2, 0.3, 1.1, false).rotation.x = PI / 2
		P.call("old_tyre", -10.55, 0.25, 22.25, 0.9, 1.1, false).rotation.x = PI / 2
		P.call("cement_bag", -21.0, 0.05, 6.6, 0.2, 1.0, false); P.call("cement_bag", -21.1, 0.21, 6.6, 0.5, 1.0, false); P.call("cement_bag", -20.9, 0.37, 6.55, 0.1, 1.0, false)
		P.call("old_military_compressor", -14.2, 0.05, 12.0, 0.9); P.call("small_lpg_tank", -13.0, 0.05, 14.6, 0.9); P.call("propane_tank", -13.2, 0.05, 15.3, 0.9); P.call("namaqualand_boulder_03", 34.5, -0.2, 43.0, 0.9, 0.8)
		for i in 5:
			prop("modular_chainlink_fence", Vector3((-34.0 + i * 0.0) * s, 0, (20.6 + i * 1.0) * s), PI / 2, "modular_chainlink_fence_corner_outer", 1.0, false) if false else null
		for i in 26:
			var q := Vector3(rng.randf_range(-36.5, 36.5), 0, rng.randf_range(20, 45) * s)
			if rng.randf() < 0.55: q = Vector3((HX - rng.randf_range(0.3, 0.7)) * (1 if rng.randf() < 0.5 else -1), 0, rng.randf_range(-45, 45))
			else: q.z = (HZ - rng.randf_range(0.3, 0.7)) * s
			prop("weed_plant_02", q, rng.randf() * 6, "weed_plant_02_%s_LOD0" % ["a", "b", "c"][rng.randi() % 3], rng.randf_range(1.6, 2.6), false)
			prop("grass_medium_01", q + Vector3(rng.randf_range(-0.4, 0.4), 0, rng.randf_range(-0.2, 0.2)), rng.randf() * 6, "grass_medium_01_tall_%s_LOD0" % ["a", "b", "c"][rng.randi() % 3], rng.randf_range(1.2, 2.0), false)
	# Rohrleitungen an der Halle
	for z in [-15.2, 15.2]:
		for y in [0.98, 2.93, 4.88]: prop("modular_industrial_pipes_01", Vector3(-11.6, y, z), PI / 2, "modular_industrial_pipes_01_pipe02", 1.0, false)
	for i in 9: prop("modular_airduct_rectangular_01", Vector3(-14.2, 5.7, -14.0 + i * 1.8 * 1.75), 0, "modular_airduct_rectangular_01_tripple_01", 1.7, false)
	for z in [-9.0, 9.0]: prop("rollershutter_door", Vector3(-11.75, 0, z * 2.15 - signf(z) * 3.2), PI / 2, "rollershutter_door_graffiti", 1.0, false)
	for q in [[-12.0, 5.2, -11.6], [-12.0, 5.2, 11.6]]: prop("security_camera_01", Vector3(-11.7, q[1], q[2]), PI / 2, "", 1.2, false)

func _backdrop() -> void:
	# Hafenkräne, Hallen und Containerstapel außerhalb der Mauer
	for q in [[-20.0, 85.0], [30.0, 95.0], [70.0, -20.0], [-15.0, -92.0]]: _crane(Vector3(q[0], 0, q[1]), 0.0 if absf(q[1]) > 50 else PI / 2)
	for q in [[-62, -10, 26, 14, 70, "sheet2"], [-20, -64, 44, 11, 18, "sheet"], [40, -66, 34, 16, 20, "brick"], [66, 34, 24, 12, 44, "concrete"], [10, 66, 50, 9, 14, "sheet2"], [-48, 66, 30, 19, 20, "concrete"]]:
		box(q[5], Vector3(q[0], q[3] / 2.0, q[1]), Vector3(q[2], q[3], q[4]), 0, false, 0.05)
		box("roof", Vector3(q[0], q[3] + 0.3, q[1]), Vector3(q[2] + 1.0, 0.6, q[4] + 1.0), 0, false, 0.05)
	for q in [[-62.0, 36.0], [56.0, 66.0], [48.0, -44.0]]:
		for i in 3:
			var c := Vector3(q[0] + i * 7.5, 9, q[1]); var s := _st("concrete2", c)
			for j in 20:
				var a0 := TAU * j / 20; var a1 := TAU * (j + 1) / 20; var n0 := Vector3(cos(a0), 0, sin(a0)); var n1 := Vector3(cos(a1), 0, sin(a1))
				quad(s, c + n0 * 3.5 - Vector3.UP * 9, c + n1 * 3.5 - Vector3.UP * 9, c + n1 * 3.5 + Vector3.UP * 9, c + n0 * 3.5 + Vector3.UP * 9, n0, n1, n1, n0, Color(0, 0, 0))
				quad(s, c + n0 * 3.5 + Vector3.UP * 9, c + n1 * 3.5 + Vector3.UP * 9, c + Vector3.UP * 10.5, c + Vector3.UP * 10.5, Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP, Color(0, 0, 0))
	for i in 16:
		var side := i % 4
		var p := Vector3(rng.randf_range(-34, 34), 0, 0)
		match side:
			0: p.z = HZ + 3.2
			1: p.z = -HZ - 3.2
			2: p = Vector3(HX + 3.0, 0, rng.randf_range(-42, 42))
			3: p = Vector3(-HX - 3.0, 0, rng.randf_range(-42, 42))
		for y in 2 + rng.randi() % 3: container(p + Vector3(0, y * 2.6, 0), PI / 2 if side < 2 else 0.0)

func _crane(p: Vector3, ry: float) -> void:
	var X := Transform3D(Basis(Vector3.UP, ry), p)
	var b := func(c: Vector3, s: Vector3, m := "redsteel"): box_mesh(_st(m, X * c), X * Transform3D(Basis(), c), s, 0.05)
	for sx in [-9.0, 9.0]:
		for sz in [-7.0, 7.0]: b.call(Vector3(sx, 14, sz), Vector3(1.2, 28, 1.2))
		b.call(Vector3(sx, 28, 0), Vector3(1.2, 1.6, 15)); b.call(Vector3(sx, 10, 0), Vector3(0.8, 1.0, 14))
	for sz in [-7.0, 7.0]: b.call(Vector3(0, 28, sz), Vector3(18, 1.6, 1.2))
	for sx in [-3.0, 3.0]: b.call(Vector3(sx, 30, -6), Vector3(0.9, 1.8, 62))
	b.call(Vector3(0, 40, -2), Vector3(1.0, 20, 1.0)); b.call(Vector3(0, 32, 14), Vector3(7, 4, 7), "white")
	for q in [[-20.0, 0.52], [14.0, -0.62]]:
		var c := Vector3(0, 40, q[0] * 0.55)
		box_mesh(_st("redsteel", X * c), X * Transform3D(Basis(Vector3.RIGHT, -q[1]), c), Vector3(0.3, 0.3, absf(q[0]) * 1.5), 0.02)

# ---------------------------------------------------------------- Licht
func _lighting() -> void:
	env = Environment.new()
	var sky := Sky.new(); var pm := PanoramaSkyMaterial.new(); pm.panorama = load(sky_file); pm.energy_multiplier = 1.0
	sky.sky_material = pm; sky.radiance_size = Sky.RADIANCE_SIZE_512
	env.sdfgi_cascades = 4; env.sdfgi_min_cell_size = 0.25; env.sdfgi_use_occlusion = true; env.sdfgi_read_sky_light = true; env.sdfgi_energy = 1.25; env.sdfgi_bounce_feedback = 0.45; env.sdfgi_y_scale = Environment.SDFGI_Y_SCALE_75_PERCENT
	env.background_mode = Environment.BG_SKY; env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.ambient_light_energy = 1.25
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.tonemap_exposure = 1.3
	env.glow_enabled = true; env.glow_intensity = 0.55; env.glow_strength = 1.0; env.glow_bloom = 0.03; env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT; env.glow_hdr_threshold = 1.1
	env.ssao_enabled = true; env.ssao_radius = 1.4; env.ssao_intensity = 2.6; env.ssao_power = 1.4; env.ssao_light_affect = 0.12
	env.adjustment_enabled = true; env.adjustment_contrast = 1.12; env.adjustment_saturation = 1.10
	env.volumetric_fog_enabled = true; env.volumetric_fog_density = 0.0055; env.volumetric_fog_albedo = Color(0.86, 0.86, 0.9); env.volumetric_fog_anisotropy = 0.45; env.volumetric_fog_length = 90; env.volumetric_fog_ambient_inject = 0.05; env.volumetric_fog_sky_affect = 0.15
	env.fog_enabled = true; env.fog_light_color = Color(0.62, 0.58, 0.56); env.fog_density = 0.0011; env.fog_sky_affect = 0.0; env.fog_sun_scatter = 0.08; env.fog_aerial_perspective = 0.5
	var we := WorldEnvironment.new(); we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	var im := (load(sky_file) as Texture2D).get_image()
	sun.basis = Basis.looking_at(-_sun_dir(im), Vector3.UP)
	sun.light_color = Color(1.0, 0.80, 0.58); sun.light_energy = 3.4; sun.light_angular_distance = 0.6
	sun.shadow_enabled = true; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS; sun.directional_shadow_max_distance = 95; sun.directional_shadow_split_1 = 0.07; sun.directional_shadow_split_2 = 0.2; sun.directional_shadow_split_3 = 0.48; sun.directional_shadow_blend_splits = true
	sun.shadow_bias = 0.04; sun.shadow_normal_bias = 1.2; sun.light_volumetric_fog_energy = 1.2
	add_child(sun)
	# Aufhellung der Schattenseiten, wenn SDFGI das Umgebungslicht ersetzt
	fill = DirectionalLight3D.new(); var sd := _sun_dir(im); fill.basis = Basis.looking_at(Vector3(sd.x, -0.55, sd.z).normalized(), Vector3.UP)
	fill.light_specular = 0.0; fill.light_indirect_energy = 0.0; fill.light_volumetric_fog_energy = 0.0; fill.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY; fill.shadow_enabled = false; add_child(fill)
	_lights()

func _lights() -> void:
	# Hallenlampen
	for x in [-28.0, -18.0]:
		for z in [-12.5, 0.0, 12.5]:
			prop("hanging_industrial_lamp", Vector3(x, 6.7, z), rng.randf(), "", 1.3, false)
			_lamp(Vector3(x, 4.95, z), Color(1.0, 0.72, 0.42), 8.0, 13.0, true)
	for y in [0.0, 3.5]:
		for z in [-9.2, 0.0, 9.2]:
			prop("mounted_fluorescent_lights", Vector3(23.0, y + 3.32, z), 0, "mounted_fluorescent_lights_a", 1.6, false)
			_lamp(Vector3(23.0, y + 3.0, z), Color(0.78, 0.9, 1.0), 3.6, 9.0, false)
			var g := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(1.35, 0.03, 0.05); g.mesh = b; g.material_override = glow(Color(0.8, 0.92, 1.0), 6.0); g.position = Vector3(23.0, y + 3.24, z); add_child(g)
	for z in [-7.4, 7.4]: _lamp(Vector3(17.2, 4.0, z), Color(1.0, 0.65, 0.33), 3.0, 9, false)
	for q in [Vector3(-9.5, 0, 28), Vector3(9.5, 0, -28), Vector3(13.2, 0, 3.0), Vector3(-9.6, 0, -3.0)]:
		_mast(q)
		_lamp(q + Vector3(0, 5.6, 0), Color(1.0, 0.66, 0.34), 3.6, 11, false)
	_probes([[Vector3(-23, 3.8, 0), Vector3(22, 7.6, 38), true], [Vector3(25.5, 1.75, 0), Vector3(15, 3.5, 26), true], [Vector3(25.5, 5.3, 0), Vector3(15, 3.5, 26), true], [Vector3(3, 5, 0), Vector3(29, 12, 92), false]])

## Reflexionssonden: [Mitte, Größe, Innenraum]
func _probes(list: Array) -> void:
	for q in list:
		var rp := ReflectionProbe.new(); rp.position = q[0]; rp.size = q[1]; rp.interior = q[2]; rp.box_projection = true; rp.update_mode = ReflectionProbe.UPDATE_ONCE; rp.max_distance = 80; rp.enable_shadows = false
		rp.blend_distance = 1.5
		# Die Sonden liefern nur Spiegelungen. Ihr Umgebungslicht hat alles im Schatten schwarz gemacht.
		rp.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
		add_child(rp); probes.append(rp)

func _mast(p: Vector3) -> void:
	box("concrete2", p + Vector3.UP * 0.2, Vector3(0.6, 0.4, 0.6), 0, true, 0.04)
	collider(Transform3D(Basis(), p + Vector3.UP * 3.2), Vector3(0.16, 6.0, 0.16))
	tube("steel", p + Vector3.UP * 0.4, p + Vector3.UP * 6.2, 0.10, 0.065, false, 18); tube("steel", p + Vector3.UP * 0.38, p + Vector3.UP * 0.46, 0.2, -1, true, 18); _ball("steel", p + Vector3.UP * 6.2, 0.07)
	box("steel", p + Vector3.UP * 6.15, Vector3(1.9, 0.1, 0.1), 0, false, 0.02)
	for x in [-0.75, 0.75]:
		box("steel", p + Vector3(x, 6.05, 0.08), Vector3(0.5, 0.3, 0.22), 0, false, 0.03, Vector3(-0.5, 0, 0))
		var g := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(0.42, 0.24, 0.02); g.mesh = b; g.material_override = glow(Color(1.0, 0.7, 0.4), 7.0)
		g.position = p + Vector3(x, 6.0, 0.20); g.rotation.x = 0.5; add_child(g)

var _glow := {}
func glow(c: Color, e: float) -> StandardMaterial3D:
	var k := "%s%s" % [c, e]
	if not _glow.has(k):
		var m := StandardMaterial3D.new(); m.albedo_color = Color.BLACK; m.emission_enabled = true; m.emission = c; m.emission_energy_multiplier = e
		_glow[k] = m
	return _glow[k]

func _lamp(p: Vector3, c: Color, e: float, r: float, shadow: bool) -> void:
	var l := OmniLight3D.new(); l.position = p; l.light_color = c; l.light_energy = e; l.omni_range = r; l.omni_attenuation = 1.3; l.shadow_enabled = shadow; l.light_volumetric_fog_energy = 1.2; l.light_size = 0.1
	l.distance_fade_enabled = true; l.distance_fade_begin = 45; l.distance_fade_length = 12
	add_child(l); lamps.append(l)

static func _sun_dir(im: Image) -> Vector3:
	if im.is_compressed(): im.decompress()
	im.resize(512, 256, Image.INTERPOLATE_BILINEAR)
	var best := -1.0; var bp := Vector2()
	for y in 128:
		for x in 512:
			var l := im.get_pixel(x, y).get_luminance()
			if l > best: best = l; bp = Vector2(x + 0.5, y + 0.5)
	var th := bp.y / 256.0 * PI; var ph := bp.x / 512.0 * TAU
	# Umkehrung der Panorama-Abbildung in Godot: u = atan2(x, -z)/TAU + 0.5
	var a := ph - PI
	var d := Vector3(sin(a) * sin(th), cos(th), -cos(a) * sin(th))
	if d.y < 0.24: d.y = 0.24
	return d.normalized()

# ---------------------------------------------------------------- Spielpunkte
func _points() -> void:
	for i in 10:
		var x := -16.0 + i * 3.6
		spawns[0].append(Vector3(x, 0.1, 42.6)); spawns[1].append(Vector3(-x, 0.1, -42.6))
	flags = [Vector3(1.5, 0.05, 28.5), Vector3(0.0, 0.05, 0.0), Vector3(-1.5, 0.05, -28.5)]
	zones = [Vector3(0.0, 0.05, 0.0), Vector3(-23.0, 0.05, 2.0), Vector3(1.5, 0.05, 28.5), Vector3(25.0, 0.05, 0.0), Vector3(-1.5, 0.05, -28.5)]

func bake_nav() -> void:
	nav = NavigationRegion3D.new(); add_child(nav); NavigationServer3D.map_set_use_async_iterations(get_world_3d().navigation_map, false); NavigationServer3D.region_set_use_async_iterations(nav.get_rid(), false)
	var nm := NavigationMesh.new()
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nm.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_GROUPS_EXPLICIT
	nm.geometry_source_group_name = "nav"
	nm.geometry_collision_mask = 1
	nm.cell_size = 0.2; nm.cell_height = 0.1
	nm.agent_radius = 0.4; nm.agent_height = 1.7; nm.agent_max_climb = 0.3; nm.agent_max_slope = 48
	nm.filter_baking_aabb = AABB(Vector3(-HX, -0.5, -HZ), Vector3(2 * HX, 8.0, 2 * HZ))
	nav.navigation_mesh = nm
	var src := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(nm, src, self)
	NavigationServer3D.bake_from_source_geometry_data(nm, src)
	nav.navigation_mesh = nm
	NavigationServer3D.map_set_cell_size(get_world_3d().navigation_map, 0.2)
	NavigationServer3D.map_set_cell_height(get_world_3d().navigation_map, 0.1)

# ---------------------------------------------------------------- Neustart, Tageszeit und Grafikstufen
var barrel_pos: Array[Vector3] = []
var rain: GPUParticles3D
var is_night := false
var lamp_e: Array[float] = []

func reset_barrels() -> void:
	if barrel_pos.is_empty():
		for i in barrels.size(): barrel_pos.append(barrels[i].global_position); barrels[i].set_meta("i", i)
		return
	for b in barrels: b.get_parent().queue_free()
	barrels.clear()
	for i in barrel_pos.size(): barrel(barrel_pos[i]); barrels[-1].set_meta("i", i)

func set_time(night: bool) -> void:
	is_night = night
	if lamp_e.is_empty():
		for l in lamps: lamp_e.append(l.light_energy)
	for i in lamps.size(): lamps[i].light_energy = lamp_e[i] * (1.9 if night else 1.0); lamps[i].light_volumetric_fog_energy = 2.2 if night else 1.2
	var pm := env.sky.sky_material as PanoramaSkyMaterial
	var k: Dictionary = dark if night else day
	pm.energy_multiplier = k.sky; env.background_energy_multiplier = 1.0
	sun.light_energy = k.sun; sun.light_color = k.sun_c
	env.ambient_light_energy = k.amb; env.ambient_light_color = k.amb_c; env.ambient_light_sky_contribution = k.sky_mix; env.sdfgi_energy = k.gi
	fill.light_color = k.amb_c.lerp(Color.WHITE, 0.35); fill.light_energy = 0.07 if night else 0.3
	env.fog_light_color = k.fog; env.volumetric_fog_density = k.vfog; _expose()
	env.fog_density = k.dist; env.adjustment_saturation = k.sat
	_weather(night)
	for p in probes: p.update_mode = ReflectionProbe.UPDATE_ALWAYS; p.set_deferred("update_mode", ReflectionProbe.UPDATE_ONCE)

func _expose() -> void: env.tonemap_exposure = (dark.exp if is_night else day.exp) * (1.45 if env.sdfgi_enabled else 1.0)

func _make_rain() -> void:
	rain = GPUParticles3D.new(); rain.amount = 5200; rain.lifetime = 1.0; rain.preprocess = 1.0; rain.visibility_aabb = AABB(Vector3(-20, -14, -20), Vector3(40, 28, 40)); rain.local_coords = false
	var m := ParticleProcessMaterial.new(); m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; m.emission_box_extents = Vector3(17, 0.5, 17); m.direction = Vector3(0.06, -1, 0.03); m.spread = 1.0; m.initial_velocity_min = 15; m.initial_velocity_max = 18; m.gravity = Vector3.ZERO; m.collision_mode = ParticleProcessMaterial.COLLISION_HIDE_ON_CONTACT
	rain.process_material = m; rain.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Y_TO_VELOCITY
	var q := QuadMesh.new(); q.size = Vector2(0.009, 0.36); var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mt.albedo_color = Color(0.62, 0.72, 0.85, 0.16); mt.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y; mt.billboard_keep_scale = true; q.material = mt
	rain.draw_pass_1 = q; rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(rain)
	var h := GPUParticlesCollisionHeightField3D.new(); h.size = Vector3(HX * 2, 16, HZ * 2); h.position.y = 8; h.resolution = GPUParticlesCollisionHeightField3D.RESOLUTION_1024; h.update_mode = GPUParticlesCollisionHeightField3D.UPDATE_MODE_WHEN_MOVED; add_child(h)

func _process(_dt: float) -> void:
	if rain and rain.visible:
		var c := get_viewport().get_camera_3d()
		if c: rain.global_position = c.global_position + Vector3.UP * 9 - c.global_basis.z * Vector3(5, 0, 5)

func quality(q: int, vp: Viewport) -> void:
	fill.visible = q >= 2
	env.sdfgi_enabled = q >= 2; env.ssr_enabled = q >= 2; env.ssao_enabled = q >= 1; env.ssil_enabled = q >= 2; env.ssil_intensity = 0.9; env.ssil_radius = 4.0
	RenderingServer.environment_set_sdfgi_frames_to_converge(RenderingServer.ENV_SDFGI_CONVERGE_IN_15_FRAMES)
	_expose()
	env.ssr_max_steps = 48 if q < 3 else 80
	env.volumetric_fog_enabled = q >= 1; env.glow_enabled = true
	RenderingServer.environment_set_volumetric_fog_volume_size(64 if q < 3 else 96, 64)
	sun.directional_shadow_mode = [DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS, DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS, DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS][q]
	sun.directional_shadow_max_distance = [50, 70, 95, 120][q]
	RenderingServer.directional_shadow_atlas_set_size([2048, 3072, 4096, 8192][q], q < 2)
	RenderingServer.directional_soft_shadow_filter_set_quality([1, 2, 3, 4][q]); RenderingServer.positional_soft_shadow_filter_set_quality([1, 2, 3, 4][q])
	vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_2X, Viewport.MSAA_4X][q]
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA if q >= 1 else Viewport.SCREEN_SPACE_AA_FXAA
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if Settings.scale < 0.99 else Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = clampf(Settings.scale, 0.5, 1.0)
	vp.positional_shadow_atlas_size = [1024, 2048, 4096, 4096][q]
	for i in lamps.size(): lamps[i].distance_fade_enabled = true; lamps[i].distance_fade_begin = [22.0, 32.0, 45.0, 70.0][q]; lamps[i].distance_fade_shadow = [10.0, 20.0, 30.0, 50.0][q]; lamps[i].distance_fade_length = 8
