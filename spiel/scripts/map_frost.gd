extends "res://scripts/map_town.gd"
## Karte "Frostlager": Polarstation. Links Felsen und Wald mit Wachtürmen, in der Mitte Leitstand und Baracken, rechts der Bunker.
## Gespiegelt an z = 0.

func _init() -> void:
	sky_file = "res://assets/sky/winter.hdr"; cover_k = 0.80; cover_c = Color(0.80, 0.86, 0.95); door_frames = true
	day = {sky = 1.0, sun = 2.7, sun_c = Color(1.0, 0.80, 0.62), amb = 1.0, amb_c = Color(0.50, 0.60, 0.76), sky_mix = 0.60, gi = 1.6, fog = Color(0.60, 0.68, 0.80), vfog = 0.0045, dist = 0.0045, sat = 1.06, exp = 1.15}
	dark = {sky = 0.05, sun = 0.75, sun_c = Color(0.52, 0.68, 1.0), amb = 0.75, amb_c = Color(0.30, 0.42, 0.70), sky_mix = 0.30, gi = 3.6, fog = Color(0.035, 0.05, 0.085), vfog = 0.012, dist = 0.009, sat = 0.98, exp = 1.7}
	halls = [Rect2(-8, -6, 16, 12), Rect2(19, -20, 14, 40), Rect2(-14.4, 13, 6.8, 14), Rect2(-14.4, -27, 6.8, 14), Rect2(1.1, 15, 6.8, 14), Rect2(1.1, -29, 6.8, 14)]
	roofs = [[-8, -6, 8, 6, 6.9], [19, -20, 33, 20, 5.0], [-14.3, 13, -7.7, 27, 3.3], [-14.3, -27, -7.7, -13, 3.3], [1.2, 15, 7.8, 29, 3.3], [1.2, -29, 7.8, -15, 3.3], [-28.4, 14.6, -25.0, 18.4, 7.0], [-28.4, -18.4, -25.0, -14.6, 7.0]]
	stations.assign([Vector3(-2.5, 0, 11.0), Vector3(14, 0, 0), Vector3(-2.5, 0, -11.0)])
	views = [[Vector3(13.5, 1.8, 22), Vector3(-3, 3.2, 0)], [Vector3(-20, 1.7, 24), Vector3(-25, 2.6, 2)], [Vector3(29.6, 1.9, 19.0), Vector3(24.4, 1.4, 4)], [Vector3(-11, 1.7, 26), Vector3(-11, 1.5, 10)], [Vector3(-26.6, 6.0, 16.6), Vector3(0, 2.0, 2)], [Vector3(-3, 1.7, 41), Vector3(-2, 3.0, 0)], [Vector3(6.4, 5.1, 4), Vector3(-6, 4.4, -4)], [Vector3(14, 1.7, -9), Vector3(5, 3.4, 4)]]

func _materials() -> void:
	_mk("ice", "snow_02", 0.20, {tint = Color(1.24, 1.30, 1.42), grime = 0.0, edge = 0.0, snow = 0.0, rough_mul = 0.9})
	_mk("road", "asphalt_snow", 0.30, {grime = 0.0, edge = 0.0, snow = 0.42, tint = Color(0.9, 0.95, 1.05)})
	_mk("floor", "hangar_concrete_floor", 0.25, {grime = 0.0, normal_k = 0.45, rough_mul = 0.7, panel = Vector2(4.0, 4.0), snow = 0.0})
	_mk("clad1", "exterior_wall_cladding_03", 0.45, {tint = Color(0.40, 0.075, 0.05), tint_mix = 0.9, grime = 0.6, edge = 0.5, damp = 0.5})
	_mk("clad2", "exterior_wall_cladding_03", 0.45, {tint = Color(0.17, 0.21, 0.15), tint_mix = 0.9, grime = 0.6, edge = 0.5, damp = 0.5})
	_mk("clad3", "exterior_wall_cladding_03", 0.45, {tint = Color(0.46, 0.50, 0.54), tint_mix = 0.8, grime = 0.6, edge = 0.5, damp = 0.4})
	_mk("rock", "rock_face", 0.16, {tint = Color(0.30, 0.31, 0.33), tint_mix = 0.92, grime = 0.0, edge = 0.0, normal_k = 1.5, snow = 0.72})
	_mk("wood", "brown_planks_09", 0.7, {tint = Color(0.62, 0.52, 0.44), grime = 0.5, edge = 0.6})
	_mk("wood_g", "brown_planks_09", 0.7, {tint = Color(0.12, 0.17, 0.13), tint_mix = 0.85, grime = 0.5, edge = 1.0})
	_mk("stone", "concrete_floor_worn_001", 0.35, {grime = 0.5, edge = 0.5})
	_mk("orange", "green_metal_rust", 0.5, {tint = Color(0.62, 0.20, 0.03), tint_mix = 0.95, grime = 0.5, edge = 1.0, metal_mul = 0.2})
	_mk("dome", "exterior_wall_cladding_03", 0.05, {tint = Color(0.80, 0.82, 0.84), tint_mix = 0.9, grime = 0.2, edge = 0.0, normal_k = 0.1, snow = 0.62})
	_mk("bag", "concrete_floor_worn_001", 1.6, {tint = Color(0.95, 0.84, 0.64), tint_mix = 0.7, grime = 0.2, edge = 0.0, snow = 0.62})
	_mk("mattress", "plywood", 2.6, {tint = Color(0.16, 0.19, 0.15), tint_mix = 0.92, grime = 0.2, edge = 0.0, normal_k = 0.35, snow = 0.0})
	var g := StandardMaterial3D.new(); g.albedo_color = Color(0.03, 0.04, 0.05); g.roughness = 0.10; g.metallic_specular = 0.7; mats["pane"] = g
	var b := StandardMaterial3D.new(); b.albedo_color = Color(0.45, 0.43, 0.40); b.metallic = 0.9; b.roughness = 0.42; mats["brass"] = b

func _layout() -> void:
	_materials(); _soil(); _perimeter(); _command(); _huts(); _bunker(); _west(); _yard2(); _far()

# ---------------------------------------------------------------- Bausteine
func mound(p: Vector3, rx: float, rz: float, h: float, m := "ice") -> void:
	var pr := []; for i in 8: var t := i / 7.0; pr.append([rx * cos(t * PI * 0.5), h * (1.0 - pow(1.0 - sin(t * PI * 0.5), 1.0)) - 0.02])
	lathe(m, p, pr, 22, rz / rx)
var _nz: FastNoiseLite
## Fels mit unregelmäßiger Oberfläche
func rock(p: Vector3, sz: Vector3, ry := 0.0, col := true) -> void:
	if _nz == null: _nz = FastNoiseLite.new(); _nz.frequency = 0.55; _nz.fractal_octaves = 4; _nz.seed = 3
	var B := Basis(Vector3.UP, ry); var s := _st("rock", p); var N := 28; var M := 16; var V := []; var NN := []
	for j in M + 1:
		for i in N + 1:
			var th := PI * 0.62 * j / M; var ph := TAU * (i % N) / N; var d := Vector3(sin(th) * cos(ph), cos(th), sin(th) * sin(ph))
			# kantige Grundform statt Kugel
			var bx := d / maxf(maxf(absf(d.x), absf(d.y)), absf(d.z)); var q := d.lerp(bx, 0.55) * 0.5
			q *= 1.0 + _nz.get_noise_3dv(d * 2.2 + p * 0.7) * 0.55; q += Vector3(0, _nz.get_noise_3dv(d * 5.0 + p) * 0.08, 0); V.append(p + B * Vector3(q.x * sz.x, q.y * sz.y * 1.7 + sz.y * 0.12, q.z * sz.z))
	NN.resize(V.size()); NN.fill(Vector3.ZERO); var W := N + 1
	for j in M:
		for i in N:
			var k := [j * W + i, j * W + i + 1, (j + 1) * W + i + 1, (j + 1) * W + i]; var n: Vector3 = (V[k[2]] - V[k[0]]).cross(V[k[1]] - V[k[3]])
			if n.dot((V[k[0]] + V[k[2]]) * 0.5 - p - Vector3.UP * sz.y * 0.2) < 0: n = -n
			for x in k: NN[x] += n
	for j in M + 1: var t: Vector3 = NN[j * W] + NN[j * W + N]; NN[j * W] = t; NN[j * W + N] = t
	var tp := Vector3.ZERO; for i in W: tp += NN[i]
	for i in W: NN[i] = tp
	for j in M:
		for i in N: var k := [j * W + i, j * W + i + 1, (j + 1) * W + i + 1, (j + 1) * W + i]; quad(s, V[k[0]], V[k[1]], V[k[2]], V[k[3]], NN[k[0]].normalized(), NN[k[1]].normalized(), NN[k[2]].normalized(), NN[k[3]].normalized(), Color(0, 0, 0))
	if col:
		kind = "concrete"; collider(Transform3D(B, p + Vector3.UP * sz.y * 0.42), Vector3(sz.x * 0.86, sz.y * 0.95, sz.z * 0.86))
## Sandsackwall von a nach b
var _bag: ArrayMesh
func bags(a: Vector3, b: Vector3, rows := 4) -> void:
	if _bag == null:
		var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); var I := 12; var J := 8
		var P := func(i: int, j: int) -> Vector3: var t := PI * j / J; var u := TAU * i / I; var d := Vector3(sin(t) * cos(u), cos(t), sin(t) * sin(u)); return Vector3(signf(d.x) * pow(absf(d.x), 0.55) * 0.31, signf(d.y) * pow(absf(d.y), 0.75) * 0.115, signf(d.z) * pow(absf(d.z), 0.7) * 0.19)
		for i in I:
			for j in J:
				var q := [P.call(i, j), P.call(i + 1, j), P.call(i + 1, j + 1), P.call(i, j + 1)]; var nn := q.map(func(v): return (v * Vector3(1.6, 9.0, 4.0)).normalized()); quad(s, q[0], q[1], q[2], q[3], nn[0], nn[1], nn[2], nn[3], Color(0, 0, 0))
		s.index(); _bag = s.commit()
	var d := b - a; var L := d.length(); d /= L; var ry := atan2(-d.z, d.x); var n := maxi(1, int(L / 0.56)); var T := []
	for r in rows:
		for w in [-0.17, 0.17]:
			for i in n: T.append(Transform3D(Basis(Vector3.UP, ry + rng.randf_range(-0.08, 0.08)), a + d * ((i + 0.5 + (0.5 if r % 2 else 0.0) * (1 if i < n - 1 else 0)) * L / n) + Vector3(-d.z, 0, d.x) * w * (1.0 - r * 0.06) + Vector3.UP * (0.11 + r * 0.195)))
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = _bag; mm.instance_count = T.size(); for i in T.size(): mm.set_instance_transform(i, T[i])
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = mats["bag"]; add_child(mi); kind = "concrete"; collider(Transform3D(Basis(Vector3.UP, ry), (a + b) * 0.5 + Vector3.UP * rows * 0.0975), Vector3(L, rows * 0.195 + 0.03, 0.72))

var _twig: ArrayMesh
var _firm: ShaderMaterial
func _fir_mat() -> ShaderMaterial:
	if _firm == null: _firm = ShaderMaterial.new(); _firm.shader = preload("res://shaders/fir.gdshader"); _firm.set_shader_parameter("snow_c", cover_c)
	return _firm
var _twigm: ShaderMaterial
func _twig_mat() -> ShaderMaterial:
	if _twigm == null: _twigm = _fir_mat().duplicate(); _twigm.set_shader_parameter("tex", load("res://assets/tex/fir_twig.png")); _twigm.set_shader_parameter("use_tex", 1.0)
	return _twigm
## Ast als gebogene Fläche mit Nadeltextur
func _make_twig() -> ArrayMesh:
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); var P := func(u: float, t: float) -> Vector3: return Vector3((u - 0.5) * 1.0, 0.06 - 0.10 * t - 0.40 * t * t - absf(u - 0.5) * (0.16 + 0.30 * t), t * 1.08)
	for j in 5:
		for i in 4:
			var q := [[i / 4.0, j / 5.0], [(i + 1) / 4.0, j / 5.0], [(i + 1) / 4.0, (j + 1) / 5.0], [i / 4.0, (j + 1) / 5.0]]
			for k in [0, 1, 2, 0, 2, 3]: var c: Vector3 = P.call(q[k][0], q[k][1]); s.set_uv(Vector2(q[k][0], 1.0 - q[k][1])); s.set_normal((Vector3.UP + Vector3((q[k][0] - 0.5) * 0.9, 0, q[k][1] * 0.5)).normalized()); s.add_vertex(c)
	return s.commit()
func fir(p: Vector3, h := 7.0) -> void:
	if _twig == null: _twig = _make_twig()
	tube("wood", p, p + Vector3.UP * h * 0.96, 0.028 * h, 0.012, false, 12); collider(Transform3D(Basis(), p + Vector3.UP * 1.5), Vector3(0.045 * h, 3.0, 0.045 * h)); mound(p, 0.9, 0.9, 0.14)
	var T := []; var n := int(h * 15)
	for i in n:
		var t := pow(i / float(n), 0.85); var y := h * lerpf(0.16, 0.985, t); var L := h * 0.29 * pow(1.0 - t, 0.8) + 0.16; var up := lerpf(-0.12, 0.65, t)
		T.append(Transform3D(Basis(Vector3.UP, i * 2.39996 + rng.randf() * 0.4) * Basis(Vector3.RIGHT, -up + rng.randf_range(-0.1, 0.1)) * Basis().scaled(Vector3.ONE * L * rng.randf_range(0.85, 1.12)), p + Vector3.UP * y))
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = _twig; mm.instance_count = n; for i in n: mm.set_instance_transform(i, T[i])
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = _twig_mat(); mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; add_child(mi)
## Einfache Tanne für die Ferne
func _far_fir() -> ArrayMesh:
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); var g := RandomNumberGenerator.new(); g.seed = 8
	for k in 9:
		var y0 := 0.12 + k * 0.095; var r := 0.20 * pow(1.0 - k / 9.5, 0.9) + 0.01; var top := Vector3(0, y0 + 0.17, 0); var N := 22
		for i in N:
			var a := TAU * i / N; var b := TAU * (i + 1) / N; var ra := r * (1.0 if i % 2 else 0.62) * g.randf_range(0.85, 1.1); var rb := r * (1.0 if (i + 1) % 2 else 0.62)
			var p := Vector3(cos(a) * ra, y0 - ra * 0.18, sin(a) * ra); var q := Vector3(cos(b) * rb, y0 - rb * 0.18, sin(b) * rb); var n := (q - top).cross(p - top).normalized(); if n.y < 0: n = -n
			for v in [top, p, q]: s.set_normal(n); s.add_vertex(v)
	return s.commit()

# ---------------------------------------------------------------- Boden und Umgebung
func _soil() -> void:
	for gx in range(-4, 4):
		for gz in range(-4, 4):
			var c := Vector3(gx * 20 + 10, 0, gz * 20 + 10); var n := Vector3.UP; quad(_st("ice", c), c + Vector3(-10, 0, -10), c + Vector3(10, 0, -10), c + Vector3(10, 0, 10), c + Vector3(-10, 0, 10), n, n, n, n, Color(0, 0, 0))
	collider(Transform3D(Basis(), Vector3(0, -0.5, 0)), Vector3(160, 1, 160))
	box("road", Vector3(13.5, 0.006, 0), Vector3(6.4, 0.02, 90), 0, false, 0.01); box("road", Vector3(-3.4, 0.007, 0), Vector3(5.0, 0.02, 90), 0, false, 0.01); for s in [-1.0, 1.0]: box("road", Vector3(2, 0.008, 33 * s), Vector3(30, 0.02, 5.2), 0, false, 0.01)
func _far() -> void:
	var g := RandomNumberGenerator.new(); g.seed = 6; var mesh := _far_fir(); var T := []
	for i in 620:
		var a := g.randf() * TAU; var r := pow(g.randf(), 0.7); var p := Vector3(cos(a) * (44 + r * 75), 0, sin(a) * (52 + r * 75)); var h := g.randf_range(8, 16); T.append(Transform3D(Basis(Vector3.UP, g.randf() * TAU).scaled(Vector3(h * g.randf_range(0.8, 1.1), h, h * g.randf_range(0.8, 1.1))), p))
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = mesh; mm.instance_count = T.size(); for i in T.size(): mm.set_instance_transform(i, T[i])
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = _fir_mat(); mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; add_child(mi)
	# Bergkette
	var nz := FastNoiseLite.new(); nz.seed = 12; nz.frequency = 0.012; nz.fractal_octaves = 5; nz.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var N := 150; var M := 16
	var P := func(i: int, j: int) -> Vector3:
		var a := TAU * (i % N) / N; var r := 105.0 + j * 13.0; var v := Vector3(cos(a) * r, 0, sin(a) * r); var e := sin(PI * minf(j / 11.0, 1.0) * 0.5); v.y = e * (12.0 + 62.0 * maxf(0.0, nz.get_noise_2d(v.x, v.z) * 0.5 + 0.35) * (0.6 + 0.4 * sin(a * 2.0 + 0.8))) - 1.0; return v
	for i in N:
		for j in M:
			var q := [P.call(i, j), P.call(i + 1, j), P.call(i + 1, j + 1), P.call(i, j + 1)]; var n: Vector3 = (q[2] - q[0]).cross(q[3] - q[1]).normalized(); if n.y < 0: n = -n
			quad(st, q[0], q[1], q[2], q[3], n, n, n, n, Color(0, 0, 0))
	var m2: ShaderMaterial = mats["rock"].duplicate(); m2.set_shader_parameter("scale", 0.02); m2.set_shader_parameter("snow", 0.78)
	var mo := MeshInstance3D.new(); mo.mesh = st.commit(); mo.material_override = m2; mo.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; mo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mo)
	for q in [Vector3(52, 0, -30), Vector3(-50, 0, 48)]: _lattice(q, 26.0)
	for q in [Vector3(50, 0, 20), Vector3(58, 0, 34), Vector3(-6, 0, -62)]: lathe("steel", q, [[4.2, 0.0], [4.2, 7.0], [2.4, 8.2], [0.0, 8.4]], 28)
func _lattice(p: Vector3, h: float) -> void:
	var W := func(y: float) -> float: return lerpf(1.7, 0.45, y / h)
	for i in 4:
		var a := PI / 4 + i * PI / 2; var b := a + PI / 2; var n := int(h / 2.2); var d0 := Vector3(cos(a), 0, sin(a)); var d1 := Vector3(cos(b), 0, sin(b)); tube("redsteel", p + d0 * W.call(0.0), p + d0 * W.call(h) + Vector3.UP * h, 0.07, 0.05, false, 6)
		for k in n: var y0 := h * k / n; var y1 := h * (k + 1) / n; tube("redsteel", p + d0 * W.call(y0) + Vector3.UP * y0, p + d1 * W.call(y1) + Vector3.UP * y1, 0.03, -1, false, 5); tube("redsteel", p + d0 * W.call(y1) + Vector3.UP * y1, p + d1 * W.call(y1) + Vector3.UP * y1, 0.03, -1, false, 5)
	var g := MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = 0.22; s.height = 0.44; g.mesh = s; g.material_override = glow(Color(1, 0.08, 0.04), 9.0); g.position = p + Vector3.UP * (h + 0.3); add_child(g)

# ---------------------------------------------------------------- Leitstand in der Mitte
func _command() -> void:
	var H := 6.9
	box("floor", Vector3(0, 0.02, 0), Vector3(15.8, 0.06, 11.8), 0, false, 0.01)
	var up := [[1.6, 5.4, F + 1.0, F + 2.3], [10.6, 14.4, F + 1.0, F + 2.3], [6.6, 9.4, F + 1.0, F + 2.3]]
	for s in [-1.0, 1.0]:
		wall("concrete", Vector3(-8, 0, 6 * s), Vector3(8, 0, 6 * s), H, 0.4, [[6.6, 9.4, 0, 2.7], [2.0, 4.0, 1.1, 2.3], [12.0, 14.0, 1.1, 2.3]] + up, "clad1", 3.3)
		# Innen unten: Konsolen, Schränke, Pfeiler
		box("concrete2", Vector3(-4.0, 1.7, 2.4 * s), Vector3(0.5, 3.3, 0.5), 0, true, 0.03); box("concrete2", Vector3(4.0, 1.7, 2.4 * s), Vector3(0.5, 3.3, 0.5), 0, true, 0.03); prop("metal_office_desk", Vector3(-5.6, 0.05, 4.7 * s), PI if s > 0 else 0.0); prop("utility_box_02", Vector3(7.2, 0.05, 4.6 * s), -PI / 2); prop("industrial_pastic_container", Vector3(5.6, 0.05, 5.0 * s), 0.2, "", 1.2)
		for i in 4: _rack(Vector3(-7.4, 0.05, (1.9 + i * 0.95) * s), PI / 2)
		# Außentreppen rechts, Podest mit Tür
		ramp_stairs("grate", Vector3(9.4, 0.03, 7.0 * s), Vector3(9.4, F, 1.35 * s), 1.6); railing(Vector3(10.3, F, 0.0), Vector3(10.3, F, 1.3 * s)); for z in [1.2, 0.2]: box("steel", Vector3(10.2, F / 2, z * s), Vector3(0.14, F, 0.14), 0, false)
		# Oben: Pulte vor den Fenstern
		_desk(Vector3(-3.6, F, 4.9 * s), 0.0 if s > 0 else PI); _desk(Vector3(3.8, F, 4.9 * s), 0.0 if s > 0 else PI); box("steel", Vector3(-1.0, F + 0.55, 1.9 * s), Vector3(2.6, 1.1, 0.5), 0, true, 0.03); prop("metal_tool_chest", Vector3(6.8, F, 4.9 * s), -0.2, "", 1.1)
		for x in [-5.0, 0.0, 5.0]: _tubelight(Vector3(x, 3.12, 2.9 * s), Color(1.0, 0.86, 0.66)); _tubelight(Vector3(x, H - 0.2, 2.6 * s), Color(0.75, 0.88, 1.0))
		sign_(Vector3(0, 3.02, 6.24 * s), 0 if s > 0 else PI, Vector2(3.0, 0.6), "LEITSTAND", Color(0.03, 0.05, 0.07), Color(0.95, 0.75, 0.3), 130)
		for x in [-7.6, 7.6]: pipe("steel", [Vector3(x, H, 6.3 * s), Vector3(x, 0.3, 6.3 * s)], 0.06)
		mound(Vector3(-6.4, 0, 7.1 * s), 1.6, 0.85, 0.5); mound(Vector3(6.4, 0, 7.0 * s), 1.4, 0.75, 0.35)
	wall("concrete", Vector3(-8, 0, -6), Vector3(-8, 0, 6), H, 0.4, [[4.8, 7.2, 0, 2.6], [1.4, 4.4, F + 1.0, F + 2.3], [7.6, 10.6, F + 1.0, F + 2.3]], "clad1", 3.3)
	wall("concrete", Vector3(8, 0, -6), Vector3(8, 0, 6), H, 0.4, [[4.8, 7.2, 0, 2.6], [5.0, 7.0, F, F + 2.4], [1.4, 3.8, F + 1.0, F + 2.3], [8.2, 10.6, F + 1.0, F + 2.3]], "clad1", 3.3)
	box("floor", Vector3(0, F - 0.1, 0), Vector3(15.7, 0.2, 11.7), 0, true, 0.01); box("grate", Vector3(9.4, F - 0.06, 0), Vector3(1.9, 0.12, 2.8), 0, true, 0.01)
	box("steel", Vector3(0, 0.6, 0), Vector3(3.4, 1.2, 1.2), 0, true, 0.05); _deco("pane", Vector3(0, 1.22, 0), Vector3(3.1, 0.03, 0.95), 0, 0.005)
	box("roof", Vector3(0, H + 0.08, 0), Vector3(16.8, 0.18, 12.8), 0, true, 0.03); occluder(Vector3(0, H + 0.08, 0), Vector3(16, 0.15, 12)); for q in [[Vector3(0, H + 0.3, 6.3), Vector3(16.8, 0.4, 0.2)], [Vector3(0, H + 0.3, -6.3), Vector3(16.8, 0.4, 0.2)], [Vector3(8.3, H + 0.3, 0), Vector3(0.2, 0.4, 12.6)], [Vector3(-8.3, H + 0.3, 0), Vector3(0.2, 0.4, 12.6)]]: _deco("clad1", q[0], q[1], 0, 0.03)
	# Radarkuppel
	lathe("concrete2", Vector3(-1.5, H + 0.15, 0), [[3.1, 0.0], [3.1, 0.9], [2.9, 1.0]], 32); var pr := []; for i in 13: var t := lerpf(-0.42, PI / 2, i / 12.0); pr.append([3.5 * cos(t), 3.5 * sin(t)])
	lathe("dome", Vector3(-1.5, H + 2.5, 0), pr, 36); for i in 9: var a := TAU * i / 9; var o := Vector3(-1.5, H + 2.5, 0); for k in 9: var t0 := lerpf(-0.4, 1.5, k / 9.0); var t1 := lerpf(-0.4, 1.5, (k + 1) / 9.0); var a0 := a + k * 0.16; var a1 := a0 + 0.16; tube("steel", o + Vector3(cos(a0) * cos(t0), sin(t0), sin(a0) * cos(t0)) * 3.52, o + Vector3(cos(a1) * cos(t1), sin(t1), sin(a1) * cos(t1)) * 3.52, 0.022, -1, false, 5)
	for q in [Vector3(5.5, H + 0.2, 4), Vector3(6.4, H + 0.2, -3.6)]: tube("steel", q, q + Vector3.UP * 5.0, 0.045, 0.02); for k in 5: tube("steel", q + Vector3(-0.7 + k * 0.1, 2.6 + k * 0.42, 0), q + Vector3(0.7 - k * 0.1, 2.6 + k * 0.42, 0), 0.012, -1, false, 5)
	dish(Vector3(4.0, H + 0.2, -1.0), 2.4); box("steel", Vector3(4.6, H + 0.6, 1.8), Vector3(1.5, 0.9, 1.2), 0, false, 0.05)
func _rack(p: Vector3, ry: float) -> void:
	box("steel", p + Vector3.UP * 1.0, Vector3(0.9, 2.0, 0.7), ry, true, 0.02); var X := Transform3D(Basis(Vector3.UP, ry), p)
	for i in 8: _deco("rubber", X * Vector3(0, 0.25 + i * 0.22, 0.36), Vector3(0.78, 0.19, 0.02), ry, 0.004)
	for i in 10: var g := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(0.018, 0.018, 0.01); g.mesh = b; g.material_override = glow([Color(0.1, 1, 0.3), Color(1, 0.55, 0.1), Color(0.2, 0.6, 1)][i % 3], 4.0); g.position = X * Vector3(-0.32 + (i % 5) * 0.09, 0.3 + (i * 5 % 8) * 0.22, 0.375); g.rotation.y = ry; g.visibility_range_end = 25; add_child(g)
func _desk(p: Vector3, ry: float) -> void:
	var X := Transform3D(Basis(Vector3.UP, ry), p); box("steel", X * Vector3(0, 0.42, 0), Vector3(3.2, 0.84, 0.8), ry, true, 0.03); _deco("rubber", X * Vector3(0, 0.86, 0), Vector3(3.3, 0.04, 0.9), ry, 0.01)
	for i in 3:
		var q := X * Vector3(-1.05 + i * 1.05, 1.12, 0.12); _deco("rubber", q, Vector3(0.72, 0.44, 0.05), ry, 0.012); _deco("rubber", q - Vector3.UP * 0.2, Vector3(0.1, 0.2, 0.1), ry, 0.01)
		for f in [-1.0, 1.0]:
			if f > 0: continue
			var g := MeshInstance3D.new(); var b := QuadMesh.new(); b.size = Vector2(0.66, 0.38); g.mesh = b; g.material_override = glow([Color(0.05, 0.32, 0.20), Color(0.05, 0.18, 0.36), Color(0.30, 0.18, 0.04)][i], 1.3); g.position = q + X.basis * Vector3(0, 0, -0.03); g.rotation.y = ry + PI; add_child(g)
func _tubelight(p: Vector3, c: Color, e := 3.2) -> void:
	_deco("white", p + Vector3.UP * 0.05, Vector3(1.4, 0.07, 0.22), 0, 0.01); var g := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(1.3, 0.03, 0.1); g.mesh = b; g.material_override = glow(c, 6.0); g.position = p; add_child(g); _lamp(p - Vector3.UP * 0.25, c, e, 8.0, false)

# ---------------------------------------------------------------- Rundbaracken
func _huts() -> void:
	for s in [-1.0, 1.0]: _hut(Vector3(-11, 0, 20 * s), 14.0, "clad2", s); _hut(Vector3(4.5, 0, 22 * s), 14.0, "roof", s)
func _hut(p: Vector3, L: float, m: String, sd: float) -> void:
	var R := 3.35; var N := 16; var st := _st(m if m != "clad2" else "roof", p); var o := p
	# Wellblechhaut mit Rippen, innen und außen
	var rows := int(L / 0.5)
	for i in N:
		var a0 := PI * i / N; var a1 := PI * (i + 1) / N; var n0 := Vector3(cos(a0), sin(a0), 0); var n1 := Vector3(cos(a1), sin(a1), 0)
		for k in rows:
			var z0 := -L / 2 + L * k / rows; var z1 := -L / 2 + L * (k + 1) / rows; var zm := (z0 + z1) / 2; var r1 := R + 0.05
			for q in [[z0, zm, R, r1, -0.35], [zm, z1, r1, R, 0.35]]:
				var f0 := (n0 + Vector3(0, 0, q[4])).normalized(); var f1 := (n1 + Vector3(0, 0, q[4])).normalized(); quad(st, o + n0 * q[2] + Vector3(0, 0, q[0]), o + n1 * q[2] + Vector3(0, 0, q[0]), o + n1 * q[3] + Vector3(0, 0, q[1]), o + n0 * q[3] + Vector3(0, 0, q[1]), f0, f1, f1, f0, Color(0, 0, 0))
			quad(_st("clad3", p), o + n0 * (R - 0.08) + Vector3(0, 0, z0), o + n1 * (R - 0.08) + Vector3(0, 0, z0), o + n1 * (R - 0.08) + Vector3(0, 0, z1), o + n0 * (R - 0.08) + Vector3(0, 0, z1), -n0, -n1, -n1, -n0, Color(0, 0, 0))
	kind = "metal"
	for i in 8:
		var a := PI * (i + 0.5) / 8; collider(Transform3D(Basis(Vector3.BACK, a), p + Vector3(cos(a), sin(a), 0) * R), Vector3(0.12, 2 * R * sin(PI / 16) + 0.1, L))
	for z in range(6): # Spanten
		for i in N: var a0 := PI * i / N; var a1 := PI * (i + 1) / N; var zz := -L / 2 + 0.4 + z * (L - 0.8) / 5; tube("steel", p + Vector3(cos(a0) * (R - 0.13), sin(a0) * (R - 0.13), zz), p + Vector3(cos(a1) * (R - 0.13), sin(a1) * (R - 0.13), zz), 0.045, -1, false, 6)
	box("floor", p + Vector3(0, 0.02, 0), Vector3(2 * R - 0.1, 0.06, L), 0, false, 0.01)
	# Stirnwände mit Tür und Fenstern
	for e in [-1.0, 1.0]:
		var z: float = p.z + e * L / 2; var ry := 0.0 if e > 0 else PI; var n := 24
		for i in n:
			var x0 := -R + 2 * R * i / n; var x1 := x0 + 2 * R / n; var lo := 2.45 if absf((x0 + x1) / 2) < 1.0 else 0.0; var y0 := sqrt(maxf(0.0, R * R - x0 * x0)); var y1 := sqrt(maxf(0.0, R * R - x1 * x1)); var wm := _st(m if m == "clad2" else "clad1", Vector3(p.x, 1, z))
			for f in [-1.0, 1.0]: var o2 = Vector3(p.x, 0, z + f * 0.05); var nn = Vector3.BACK * f; quad(wm, o2 + Vector3(x0, lo, 0), o2 + Vector3(x1, lo, 0), o2 + Vector3(x1, maxf(y1, lo), 0), o2 + Vector3(x0, maxf(y0, lo), 0), nn, nn, nn, nn, Color(0, 0, 0))
			tube("steel", Vector3(p.x + x0, y0, z), Vector3(p.x + x1, y1, z), 0.07, -1, false, 8)
		for x in [-1.0, 1.0]: kind = "wood"; collider(Transform3D(Basis(), Vector3(p.x + x * 2.1, 1.3, z)), Vector3(2.2, 2.6, 0.14)); _deco("wood", Vector3(p.x + x * 1.05, 1.22, z), Vector3(0.12, 2.5, 0.2), 0, 0.01); window(Vector3(p.x + x * 2.0, 1.5, z + e * 0.07), ry, 0.7, 0.8, "wood_g", 1.0)
		collider(Transform3D(Basis(), Vector3(p.x, 2.95, z)), Vector3(4.4, 0.95, 0.14)); _deco("wood", Vector3(p.x, 2.5, z), Vector3(2.3, 0.14, 0.2), 0, 0.01)
		_deco("wood_g", Vector3(p.x + 1.05 + 0.5, 1.15, z + e * 0.62), Vector3(0.06, 2.3, 1.0), e * -0.5, 0.01); lantern(Vector3(p.x, 2.95, z + e * 0.35), 2.6, 0.15); mound(Vector3(p.x - 2.6, 0, z + e * 0.72), 1.0, 0.62, 0.35)
	kind = "concrete"
	mound(p + Vector3(-R - 0.72, 0, 1.0), 0.78, 5.0, 0.6); mound(p + Vector3(R + 0.72, 0, -1.0), 0.78, 4.8, 0.5)
	# Betten, Spinde, Ofen
	for i in 3:
		var z := p.z + (-4.2 + i * 3.6) * sd
		for x in ([-2.35] if i % 2 else [-2.35, 2.35]):
			_bunk(Vector3(p.x + x, 0.05, z))
		if i % 2: box("steel", Vector3(p.x + 2.3, 1.0, z), Vector3(0.55, 1.9, 1.6), 0, true, 0.02); for k in 3: _deco("rubber", Vector3(p.x + 2.02, 1.4, z - 0.5 + k * 0.5), Vector3(0.012, 0.5, 0.36), 0, 0.002)
	lathe("rust", Vector3(p.x - 0.2, 0.05, p.z + 0.9 * sd), [[0.0, 0.12], [0.30, 0.12], [0.32, 0.2], [0.30, 0.85], [0.20, 0.98], [0.09, 1.0], [0.09, 3.9], [0.16, 3.95], [0.0, 4.15]], 18); collider(Transform3D(Basis(), Vector3(p.x - 0.2, 0.55, p.z + 0.9 * sd)), Vector3(0.55, 1.1, 0.55)); _lamp(Vector3(p.x - 0.2, 0.7, p.z + 1.4 * sd), Color(1.0, 0.42, 0.14), 2.2, 4.0, false)
	prop("wooden_table_02", p + Vector3(0.5, 0.05, -2.2 * sd), 0.2, "", 1.1); prop("wooden_military_crate", p + Vector3(1.6, 0.05, 5.6 * sd), 0.1, "", 1.2)
	for z in [-4.0, 4.0]: lantern(p + Vector3(0, 2.45, z), 3.2, 0.7)
func _bunk(p: Vector3) -> void:
	for x in [-0.42, 0.42]: for z in [-0.95, 0.95]: tube("steel", p + Vector3(x, 0, z), p + Vector3(x, 1.75, z), 0.024)
	for y in [0.42, 1.38]: _deco("steel", p + Vector3(0, y, 0), Vector3(0.88, 0.06, 1.94), 0, 0.01); _deco("mattress", p + Vector3(0, y + 0.10, 0), Vector3(0.82, 0.15, 1.86), 0, 0.05); _deco("cl_w" if mats.has("cl_w") else "white", p + Vector3(0, y + 0.21, -0.72), Vector3(0.55, 0.1, 0.34), 0, 0.04)
	kind = "metal"; collider(Transform3D(Basis(), p + Vector3(0, 0.85, 0)), Vector3(0.9, 1.7, 1.96)); kind = "concrete"

# ---------------------------------------------------------------- Bunker rechts
func _bunker() -> void:
	var x0 := 19.0; var x1 := 33.0; var H := 4.8; var w := []
	box("floor", Vector3(26, 0.02, 0), Vector3(13.8, 0.06, 39.8), 0, false, 0.01)
	for z in [-14.0, -4.0, 4.0, 14.0]: w.append([z + 20 - 1.3, z + 20 + 1.3, 0, 2.7])
	for z in [-9.0, 9.0]: w.append([z + 20 - 1.6, z + 20 + 1.6, 1.3, 2.0])
	wall("concrete", Vector3(x0, 0, -20), Vector3(x0, 0, 20), H, 0.7, w); wall("concrete", Vector3(x1, 0, -20), Vector3(x1, 0, 20), H, 0.7, [])
	for s in [-1.0, 1.0]:
		wall("concrete", Vector3(x0, 0, 20 * s), Vector3(x1, 0, 20 * s), H, 0.7, [[2.0, 6.6, 0, 3.6], [10.2, 11.8, 0, 2.4]]); wall("concrete2", Vector3(x0 + 0.3, 0, 7 * s), Vector3(x1 - 0.3, 0, 7 * s), H - 0.2, 0.35, [[2.4, 4.4, 0, 2.6], [9.6, 11.8, 0, 2.6], [5.6, 8.4, 1.2, 2.3]])
		for z in [11.0, 16.0]: box("concrete2", Vector3(26, H / 2, z * s), Vector3(0.8, H, 0.8), 0, true, 0.04); _deco("lineY", Vector3(26, 0.7, z * s), Vector3(0.82, 0.3, 0.82), 0, 0.03)
		_shelf(Vector3(31.8, 0.05, 10.0 * s), 0.0); _shelf(Vector3(31.8, 0.05, 13.2 * s), 0.0); container(Vector3(22.4, 0.05, 11.2 * s), 0.0, "open", 3 if s > 0 else 2)
		prop("portable_generator", Vector3(29.6, 0.05, 17.4 * s), 0.6); prop("old_military_compressor", Vector3(21.0, 0.05, 17.6 * s) if s > 0 else Vector3(21.0, 0.05, -17.6), 1.2); prop("wooden_military_crate", Vector3(28.4, 0.05, 11.0 * s), 0.3, "", 1.35); prop("old_military_crate", Vector3(28.4, 0.65, 11.0 * s), 0.5, "", 1.0, false); prop("industrial_storage_cart", Vector3(24.4, 0.05, 17.8 * s), 0.5); barrel(Vector3(31.8, 0.05, 18.4 * s)); prop("barrel_03", Vector3(30.8, 0.05, 8.2 * s), 0.4); prop("Barrel_02", Vector3(20.2, 0.05, 8.0 * s), 1.4)
		# Mittelraum: Konsolen und Batterien
		_desk(Vector3(24.0, 0.05, 3.4 * s), 0.0 if s > 0 else PI); for i in 3: _rack(Vector3(28.4 + i * 1.0, 0.05, 6.3 * s), PI if s > 0 else 0.0)
		for z in [2.6, 10.0, 17.2]: for x in [22.6, 29.4]: _tubelight(Vector3(x, H - 0.35, z * s), Color(1.0, 0.80, 0.54) if z > 5 else Color(0.70, 0.86, 1.0), 3.6)
		pipe("steel", [Vector3(19.8, H - 0.5, 19.4 * s), Vector3(19.8, H - 0.5, 0.0)], 0.13); pipe("redsteel", [Vector3(20.2, H - 0.35, 19.4 * s), Vector3(20.2, H - 0.35, 0.0)], 0.06); pipe("steel", [Vector3(32.3, 3.6, 19.4 * s), Vector3(32.3, 3.6, 0.0)], 0.09); box("steel", Vector3(26, H - 0.55, 13.4 * s), Vector3(0.7, 0.45, 12.4), 0, false, 0.03)
		box("yellow", Vector3(23.3, 3.72, 20.42 * s), Vector3(4.9, 0.22, 0.12), 0, false, 0.02); for x in [20.7, 25.9]: tube("yellow", Vector3(x, 0, 20.9 * s), Vector3(x, 1.0, 20.9 * s), 0.09, -1, true, 16)
		sign_(Vector3(23.3, 4.25, 20.38 * s), 0 if s > 0 else PI, Vector2(3.0, 0.7), "BUNKER 7", Color(0.6, 0.45, 0.04), Color(0.04, 0.04, 0.04), 150); sign_(Vector3(18.62, 3.1, 14.0 * s), -PI / 2, Vector2(1.6, 0.5), "LAGER", Color(0.03, 0.05, 0.07), Color(0.9, 0.9, 0.88), 100)
		for q in [Vector3(22, H + 0.4, 5 * s), Vector3(30, H + 0.4, 12 * s)]: tube("steel", q, q + Vector3.UP * 1.4, 0.35, -1, true, 20); lathe("steel", q + Vector3.UP * 1.5, [[0.55, 0.0], [0.5, 0.12], [0.0, 0.35]], 20)
		mound(Vector3(17.95, 0, 9.0 * s), 0.66, 2.6, 0.5); mound(Vector3(32.0, 0, 21.3 * s), 1.0, 0.9, 0.6)
		for z in [-14.0, 14.0]: pass
	box("steel", Vector3(27.5, 0.7, 0), Vector3(1.4, 1.4, 2.6), 0, true, 0.06); for i in 4: lathe("yellow", Vector3(27.5, 1.4, -0.9 + i * 0.6), [[0.16, 0.0], [0.16, 0.5], [0.08, 0.62], [0.0, 0.64]], 14)
	box("concrete2", Vector3(26, H + 0.15, 0), Vector3(15.2, 0.5, 41.2), 0, true, 0.06); occluder(Vector3(26, H + 0.1, 0), Vector3(14, 0.3, 40)); mound(Vector3(27, H + 0.36, 8), 5, 9, 0.5); mound(Vector3(25, H + 0.36, -9), 5, 8, 0.45); _lattice(Vector3(30, H + 0.3, 0), 9.0)

# ---------------------------------------------------------------- Felsen, Wald und Wachtürme links
func _tower(p: Vector3, s: float) -> void:
	var y := 4.2
	for x in [-1.5, 1.5]: for z in [-1.7, 1.7]: box("wood", p + Vector3(x, (y + 2.5) / 2, z), Vector3(0.2, y + 2.5, 0.2), 0, true, 0.015)
	for k in [[Vector3(-1.5, 0, -1.7), Vector3(1.5, 0, -1.7)], [Vector3(-1.5, 0, 1.7), Vector3(1.5, 0, 1.7)], [Vector3(-1.5, 0, -1.7), Vector3(-1.5, 0, 1.7)]]: tube("wood", p + k[0] + Vector3.UP * 0.5, p + k[1] + Vector3.UP * (y - 0.4), 0.06); tube("wood", p + k[1] + Vector3.UP * 0.5, p + k[0] + Vector3.UP * (y - 0.4), 0.06)
	box("wood", p + Vector3(0, y - 0.08, 0), Vector3(3.4, 0.16, 3.8), 0, true, 0.01)
	for q in [[Vector3(-1.62, y + 0.5, 0), Vector3(0.1, 1.0, 3.8)], [Vector3(0, y + 0.5, -1.82 * s), Vector3(3.3, 1.0, 0.1)], [Vector3(1.62, y + 0.5, -0.5 * s), Vector3(0.1, 1.0, 2.7)]]: box("wood", p + q[0], q[1], 0, true, 0.01)
	bags(p + Vector3(-1.2, y, -1.45 * s), p + Vector3(1.2, y, -1.45 * s), 4)
	box("roof", p + Vector3(0, y + 2.6, 0), Vector3(4.2, 0.1, 4.6), 0, false, 0.02); _deco("wood", p + Vector3(0, y + 2.45, 0), Vector3(3.6, 0.16, 0.16)); lantern(p + Vector3(0, y + 1.95, 0), 2.6, 0.3)
	# Treppe von hinten
	ramp_stairs("wood", p + Vector3(0.6, 0.03, 8.2 * s), p + Vector3(0.6, y, 1.95 * s), 1.5)
func _west() -> void:
	for s in [-1.0, 1.0]:
		_tower(Vector3(-26.7, 0, 16.5 * s), s)
		for q in [[-29.8, 7.0, 4.4, 2.6, 3.4, 0.4], [-21.4, 4.8, 3.0, 1.7, 2.6, 1.1], [-32.0, 13.6, 3.6, 3.4, 4.0, 0.2], [-20.0, 11.4, 2.2, 1.3, 2.0, 0.7], [-22.0, 28.6, 3.4, 2.0, 2.8, 0.9], [-31.4, 24.4, 3.2, 2.2, 4.0, 1.5], [-27.6, 33.4, 3.0, 1.6, 2.2, 0.3]]: rock(Vector3(q[0], 0, q[1] * s), Vector3(q[2], q[3], q[4]), q[5] * s)
		for z in [3.0, 11.0, 19.5, 28.0, 36.5, 43.0]: rock(Vector3(-37.0, 0, z * s), Vector3(6.5, rng.randf_range(4.5, 8.0), 9.5), rng.randf() * 0.5, z < 40)
		for q in [[-24.6, 8.8, 7.6], [-33.0, 10.2, 9.0], [-19.4, 17.2, 6.6], [-31.0, 19.4, 8.6], [-24.4, 25.6, 8.0], [-33.2, 29.6, 9.4], [-19.0, 24.0, 5.6], [-22.0, 37.4, 8.4], [-32.4, 39.0, 9.0], [-26.8, 1.8, 6.2], [-16.6, 33.4, 7.0]]: fir(Vector3(q[0], 0, q[1] * s), q[2])
		bags(Vector3(-24.0, 0, 1.6 * s), Vector3(-19.4, 0, 1.6 * s)); bags(Vector3(-19.4, 0, 20.2 * s), Vector3(-16.6, 0, 20.6 * s)); bags(Vector3(-30.6, 0, 1.4 * s), Vector3(-28.4, 0, 2.6 * s), 5)
		for q in [[-21.0, 7.6, 2.0, 1.4, 0.35], [-28.0, 11.0, 2.6, 1.8, 0.4], [-18.0, 29.0, 2.4, 1.6, 0.4], [-29.0, 28.0, 3.0, 2.0, 0.45]]: mound(Vector3(q[0], 0, q[1] * s), q[2], q[3], q[4])
		prop("wooden_military_crate", Vector3(-22.6, 0, 14.0 * s), 0.5, "", 1.35); prop("wooden_crate_02", Vector3(-28.2, 0, 20.0 * s), 0.2, "", 1.4); prop("covered_car", Vector3(-17.4, 0, 8.4 * s), 0.25 * s)

# ---------------------------------------------------------------- Hof
func _snowcat(p: Vector3, ry: float) -> void:
	var X := Transform3D(Basis(Vector3.UP, ry), p)
	for x in [-1.05, 1.05]:
		_deco("rubber", X * Vector3(x, 0.55, 0), Vector3(0.72, 0.16, 4.3), ry, 0.05); _deco("rubber", X * Vector3(x, 0.10, 0), Vector3(0.72, 0.16, 3.7), ry, 0.05)
		for e in [-1.0, 1.0]: tube("rubber", X * Vector3(x - 0.36, 0.34, e * 2.0), X * Vector3(x + 0.36, 0.34, e * 2.0), 0.30, -1, true, 18)
		for i in 5: tube("steel", X * Vector3(x - 0.3, 0.33, -1.4 + i * 0.7), X * Vector3(x + 0.38, 0.33, -1.4 + i * 0.7), 0.24, -1, true, 18)
		for i in 16: _deco("steel", X * Vector3(x, 0.65, -1.95 + i * 0.26), Vector3(0.74, 0.05, 0.05), ry, 0.01)
	_deco("orange", X * Vector3(0, 0.98, 0.1), Vector3(2.0, 0.72, 4.1), ry, 0.10); _deco("orange", X * Vector3(0, 1.75, 0.95), Vector3(1.9, 1.05, 1.9), ry, 0.16); _deco("pane", X * Vector3(0, 1.82, 1.91), Vector3(1.6, 0.66, 0.03), ry, 0.01); for x in [-0.955, 0.955]: _deco("pane", X * Vector3(x, 1.82, 0.95), Vector3(0.03, 0.62, 1.4), ry, 0.01)
	_deco("steel", X * Vector3(0, 0.75, 2.75), Vector3(2.9, 0.95, 0.10), ry, 0.03); for x in [-0.7, 0.7]: _deco("yellow", X * Vector3(x, 0.6, 2.35), Vector3(0.12, 0.12, 0.8), ry, 0.02); var g := MeshInstance3D.new(); var b := SphereMesh.new(); b.radius = 0.11; b.height = 0.22; g.mesh = b; g.material_override = glow(Color(1, 0.72, 0.4), 5.0); g.position = X * Vector3(x, 1.42, 1.95); add_child(g)
	_deco("steel", X * Vector3(0, 1.45, -1.0), Vector3(1.9, 0.22, 1.9), ry, 0.03); for i in 3: _ball("wood", X * Vector3(-0.5 + i * 0.5, 1.72, -1.0), 0.24)
	kind = "metal"; collider(X * Transform3D(Basis(), Vector3(0, 0.75, 0.1)), Vector3(2.8, 1.5, 4.6)); collider(X * Transform3D(Basis(), Vector3(0, 1.75, 0.95)), Vector3(1.9, 1.1, 1.9)); kind = "concrete"
func _fuel(p: Vector3, ry: float, m := "white") -> void:
	var X := Transform3D(Basis(Vector3.UP, ry), p); tube(m, X * Vector3(-2.2, 1.35, 0), X * Vector3(2.2, 1.35, 0), 1.0, -1, false, 28); for e in [-1.0, 1.0]: var c := X * Vector3(e * 2.2, 1.35, 0); tube(m, c, c + X.basis * Vector3(e * 0.22, 0, 0), 1.0, 0.72, true, 28)
	for x in [-1.4, 1.4]: _deco("steel", X * Vector3(x, 0.35, 0), Vector3(0.22, 0.7, 1.7), ry, 0.02); for a in 12: var t0 := TAU * a / 12; var t1 := TAU * (a + 1) / 12; tube("steel", X * Vector3(x, 1.35 + sin(t0) * 1.02, cos(t0) * 1.02), X * Vector3(x, 1.35 + sin(t1) * 1.02, cos(t1) * 1.02), 0.03, -1, false, 5)
	tube("steel", X * Vector3(0, 2.3, 0), X * Vector3(0, 2.6, 0), 0.22, -1, true, 16); kind = "metal"; collider(X * Transform3D(Basis(), Vector3(0, 1.2, 0)), Vector3(4.8, 2.4, 1.9)); kind = "concrete"
	sign_(X * Vector3(0, 1.4, 1.03), ry, Vector2(1.1, 0.42), "DIESEL", Color(0.7, 0.1, 0.05), Color.WHITE, 80)
func _yard2() -> void:
	for s in [-1.0, 1.0]:
		_snowcat(Vector3(13.2, 0, 10.4 * s), 0.35 if s > 0 else PI - 0.35); _fuel(Vector3(-2.6, 0, 15.0 * s), PI / 2 + 0.05, "white"); _fuel(Vector3(12.0, 0, 25.6 * s), 0.1, "orange")
		container(Vector3(15.0, 0, 18.0 * s), 0.12, "closed", 1 if s > 0 else 5); container(Vector3(-15.2, 0, 36.6 * s), PI / 2, "closed", 7 if s > 0 else 6); container(Vector3(24.0, 0, 33.0 * s), 0.3 * s, "open", 0 if s > 0 else 3); container(Vector3(30.6, 0, 29.0 * s), 0, "closed", 4); container(Vector3(30.6, 2.6, 29.2 * s), 0.05, "closed", 2)
		bags(Vector3(-5.6, 0, 9.6 * s), Vector3(-1.4, 0, 9.6 * s)); bags(Vector3(9.0, 0, 13.4 * s), Vector3(10.2, 0, 15.6 * s)); bags(Vector3(-4.6, 0, 33.6 * s), Vector3(0.4, 0, 33.6 * s)); bags(Vector3(10.4, 0, 35.8 * s), Vector3(14.6, 0, 35.8 * s), 5); bags(Vector3(15.8, 0, 3.0 * s), Vector3(15.8, 0, 5.6 * s))
		for q in [[-4.6, 23.8, 0.2], [-2.4, 24.0, -0.1], [11.8, 30.8, 0.1], [20.6, 27.6, 1.3], [-8.4, 31.0, 0.3]]: prop("concrete_road_barrier" if rng.randf() < 0.5 else "concrete_road_barrier_02", Vector3(q[0], 0, q[1] * s), q[2], "", 1.15)
		for q in [[11.6, 5.0], [-14.6, 10.4], [-5.8, 28.8], [17.2, 23.4], [6.6, 37.6], [-23.4, 31.2]]: prop("wooden_military_crate", Vector3(q[0], 0, q[1] * s), rng.randf_range(-0.5, 0.5), "", 1.35)
		for q in [[12.4, 4.2], [-6.6, 21.6], [10.8, 23.2], [-13.4, 31.0], [22.0, 24.2], [-15.6, 13.0]]: barrel(Vector3(q[0], 0, q[1] * s))
		for q in [[16.8, 13.2], [-6.4, 12.8], [1.0, 38.6]]: prop("barrel_03", Vector3(q[0], 0, q[1] * s), rng.randf() * 6); prop("Barrel_02", Vector3(q[0] + 0.7, 0, (q[1] + 0.1) * s), rng.randf() * 6)
		for q in [[8.8, 40.0, 8.0], [-7.0, 40.6, 7.4], [19.0, 40.0, 8.8], [33.6, 38.6, 9.2], [34.4, 23.4, 7.4]]: fir(Vector3(q[0], 0, q[1] * s), q[2])
		for q in [[10.4, 28.8, 2.2, 1.4, 0.4], [-9.0, 36.0, 3.0, 1.6, 0.5], [17.6, 8.0, 1.2, 2.6, 0.4], [3.0, 42.0, 4.0, 1.6, 0.6], [26.0, 40.0, 4.0, 2.4, 0.7]]: mound(Vector3(q[0], 0, q[1] * s), q[2], q[3], q[4])
		rock(Vector3(33.6, 0, 43.0 * s), Vector3(6, 3.6, 5), 0.3); prop("portable_generator", Vector3(9.2, 0, 19.0 * s), 0.5); prop("small_lpg_tank", Vector3(8.8, 0, 30.4 * s), 0.9)
		for q in [Vector3(9.9, 0, 11.4 * s), Vector3(-7.0, 0, 30.0 * s), Vector3(18.0, 0, 30.6 * s)]: _mast(q)
		cable(Vector3(9.9, 6.1, 11.4 * s), Vector3(7.9, 6.8, 6.0 * s), 0.3); cable(Vector3(9.9, 6.1, 11.4 * s), Vector3(18.0, 6.1, 30.6 * s), 0.9); cable(Vector3(-7.0, 6.1, 30.0 * s), Vector3(-7.6, 6.8, 6.0 * s), 1.1)

func _lights() -> void:
	for s in [-1.0, 1.0]:
		for q in [Vector3(9.9, 5.6, 11.4 * s), Vector3(-7.0, 5.6, 30.0 * s), Vector3(18.0, 5.6, 30.6 * s)]: _lamp(q, Color(1.0, 0.70, 0.40), 4.0, 13, false)
		_lamp(Vector3(0, 2.9, 6.9 * s), Color(1.0, 0.72, 0.42), 2.6, 7, false)
	_probes([[Vector3(0, 1.7, 0), Vector3(16, 3.4, 12), true], [Vector3(0, 5.1, 0), Vector3(16, 3.4, 12), true], [Vector3(26, 2.4, 0), Vector3(14, 4.8, 40), true], [Vector3(13.5, 5, 0), Vector3(11, 12, 90), false]])

func _points() -> void:
	for i in 10:
		var x := -13.0 + i * 3.1; spawns[0].append(Vector3(x, 0.1, 43.6)); spawns[1].append(Vector3(x, 0.1, -43.6))
	flags = [Vector3(-2.0, 0.05, 31.0), Vector3(0, 0.05, 0), Vector3(-2.0, 0.05, -31.0)]
	zones = [Vector3(0, 0.05, 0), Vector3(-25, 0.05, 0), Vector3(-2, 0.05, 31), Vector3(26, 0.05, 0), Vector3(-2, 0.05, -31)]

# ---------------------------------------------------------------- Schneefall
func _make_rain() -> void:
	super._make_rain(); rain.amount = 5200; rain.lifetime = 7.0; rain.preprocess = 7.0; rain.transform_align = GPUParticles3D.TRANSFORM_ALIGN_DISABLED
	var m: ParticleProcessMaterial = rain.process_material; m.emission_box_extents = Vector3(17, 1.5, 17); m.direction = Vector3(0.35, -1, 0.15); m.spread = 12; m.initial_velocity_min = 1.3; m.initial_velocity_max = 2.4; m.turbulence_enabled = true; m.turbulence_noise_strength = 0.35; m.turbulence_noise_scale = 3.0; m.scale_min = 0.6; m.scale_max = 1.5
	var q := QuadMesh.new(); q.size = Vector2(0.020, 0.020); var mt := StandardMaterial3D.new(); mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.albedo_color = Color(0.92, 0.96, 1.0, 0.75); mt.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	var g := GradientTexture2D.new(); g.width = 32; g.height = 32; g.fill = GradientTexture2D.FILL_RADIAL; g.fill_from = Vector2(0.5, 0.5); g.fill_to = Vector2(0.95, 0.5); g.gradient = Gradient.new(); g.gradient.set_color(0, Color.WHITE); g.gradient.set_color(1, Color(1, 1, 1, 0)); mt.albedo_texture = g; q.material = mt; rain.draw_pass_1 = q
func _weather(night: bool) -> void:
	if not rain: _make_rain()
	rain.visible = true; rain.emitting = true; rain.amount_ratio = 1.0 if night else 0.45
func _process(_dt: float) -> void:
	var c := get_viewport().get_camera_3d()
	if rain and c: rain.global_position = c.global_position + Vector3.UP * 7
