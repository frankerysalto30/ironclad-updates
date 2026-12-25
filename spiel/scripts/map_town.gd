extends World
## Karte "Altstadt": Wüstenstadt mit Marktplatz. Links enge Gassen, in der Mitte der Markt, rechts die Hauptstraße.
## Gespiegelt an z = 0, damit beide Seiten dieselben Wege haben.

const F := 3.4      # Geschosshöhe Teehaus

func _init() -> void:
	sky_file = "res://assets/sky/noon.hdr"; cover_k = 0.18; cover_c = Color(0.72, 0.57, 0.39); door_frames = false; frame_m = "wood"; sill_m = "stone"
	day = {sky = 1.15, sun = 3.8, sun_c = Color(1.0, 0.90, 0.74), amb = 0.95, amb_c = Color(0.62, 0.60, 0.58), sky_mix = 0.55, gi = 1.8, fog = Color(0.78, 0.68, 0.54), vfog = 0.0022, dist = 0.0016, sat = 1.08, exp = 1.12}
	dark = {sky = 0.05, sun = 1.15, sun_c = Color(0.56, 0.70, 1.0), amb = 0.80, amb_c = Color(0.34, 0.44, 0.68), sky_mix = 0.30, gi = 4.0, fog = Color(0.03, 0.04, 0.07), vfog = 0.006, dist = 0.002, sat = 1.0, exp = 1.8}
	halls = [Rect2(-24, -9, 14, 18), Rect2(10, -8, 10, 16), Rect2(-24, 14, 12, 13), Rect2(-24, -27, 12, 13), Rect2(12, 16.5, 8, 11.5), Rect2(12, -28, 8, 11.5)]
	stations.assign([Vector3(0, 0, 13.5), Vector3(27, 0, 0), Vector3(0, 0, -13.5)])
	roofs = [[-24, -9, -10, 9, 7.0], [10, -8, 20, 8, 4.1], [-24, 14, -12, 27, 3.9], [-24, -27, -12, -14, 3.9], [12, 16.5, 20, 28, 4.1], [12, -28, 20, -16.5, 4.1], [-2.1, 17, 2.1, 25, 3.7], [-2.1, -25, 2.1, -17, 3.7]]
	views = [[Vector3(6.5, 1.7, 13.5), Vector3(-6, 2.6, -4)], [Vector3(27.5, 1.6, 21), Vector3(22, 2.4, -8)], [Vector3(-29, 1.7, 9), Vector3(-28, 2.2, -14)], [Vector3(15, 5.7, 5), Vector3(-10, 1.6, -6)], [Vector3(-11.4, 5.0, 1.4), Vector3(3, 1.0, -3)], [Vector3(-14, 1.7, 5), Vector3(-22, 1.5, -5)], [Vector3(0, 1.7, 38), Vector3(0, 2.4, 0)], [Vector3(15.5, 1.7, 7), Vector3(13, 1.4, -8)]]

func _materials() -> void:
	_mk("sand", "sandy_gravel_02", 0.22, {tint = Color(1.62, 1.72, 1.70), grime = 0.0, edge = 0.0, snow = 0.0, yard = 1.0})
	_mk("pave", "concrete_floor_worn_001", 0.35, {tint = Color(1.22, 0.98, 0.72), grime = 0.0, panel = Vector2(1.3, 0.9), edge = 0.3, snow = 0.08})
	_mk("wall1", "sandstone_blocks_04", 0.30, {tint = Color(1.0, 0.94, 0.86), damp = 0.35, grime = 0.45, edge = 0.4})
	_mk("wall2", "sandstone_blocks_04", 0.33, {tint = Color(1.12, 1.16, 1.18), damp = 0.35, grime = 0.5, edge = 0.4})
	_mk("wall3", "sandstone_blocks_04", 0.28, {tint = Color(1.02, 0.72, 0.56), damp = 0.35, grime = 0.4, edge = 0.4})
	_mk("wall4", "damaged_plaster", 0.33, {tint = Color(1.10, 1.02, 0.92), damp = 0.4, grime = 0.4, edge = 0.4})
	_mk("stone", "white_sandstone_bricks", 0.42, {tint = Color(1.25, 1.12, 0.92), damp = 0.3, grime = 0.4, edge = 0.6})
	_mk("tiles", "terracotta_floor_tiles", 0.45, {tint = Color(1.5, 1.35, 1.25), grime = 0.0, rough_mul = 0.8})
	_mk("wood", "brown_planks_09", 0.7, {tint = Color(0.62, 0.50, 0.40), grime = 0.4, edge = 0.6})
	_mk("wood_b", "brown_planks_09", 0.7, {tint = Color(0.10, 0.30, 0.42), tint_mix = 0.85, grime = 0.5, edge = 1.0})
	_mk("wood_g", "brown_planks_09", 0.7, {tint = Color(0.14, 0.30, 0.20), tint_mix = 0.85, grime = 0.5, edge = 1.0})
	_mk("clay", "sandstone_blocks_04", 1.1, {tint = Color(0.78, 0.40, 0.26), grime = 0.4, edge = 0.4})
	for q in [["cl_r", Color(0.42, 0.06, 0.045)], ["cl_w", Color(0.62, 0.56, 0.46)], ["cl_b", Color(0.05, 0.16, 0.30)], ["cl_o", Color(0.62, 0.27, 0.05)], ["cl_g", Color(0.10, 0.22, 0.14)]]:
		_mk(q[0], "plywood", 2.6, {tint = q[1], tint_mix = 0.92, grime = 0.35, edge = 0.0, metal_mul = 0.0, normal_k = 0.35, snow = 0.0})
	_mk("water", "concrete_floor_worn_001", 0.35, {tint = Color(0.06, 0.13, 0.13), tint_mix = 1.0, grime = 0.0, rough_mul = 0.05, normal_k = 0.02, snow = 0.0})
	var g := StandardMaterial3D.new(); g.albedo_color = Color(0.025, 0.03, 0.035); g.roughness = 0.12; g.metallic_specular = 0.7; mats["pane"] = g
	var b := StandardMaterial3D.new(); b.albedo_color = Color(0.72, 0.50, 0.20); b.metallic = 0.95; b.roughness = 0.34; mats["brass"] = b

func _layout() -> void:
	_materials(); _soil(); _rim(); _market(); _teahouse(); _garage(); _blocks(); _alley(); _street(); _start_areas(); _far()

# ---------------------------------------------------------------- Bausteine
## Löcher einer Wand, gemessen von der Kartenmitte aus, auf die gespiegelte Seite übertragen
func _m(h: Array, L: float, s: float) -> Array: return h if s > 0 else h.map(func(q): return [L - q[1], L - q[0], q[2], q[3]])
func _wz(m: String, x: float, z0: float, z1: float, s: float, h: float, holes := [], th := 0.4) -> void:
	var a := minf(z0 * s, z1 * s); var b := maxf(z0 * s, z1 * s); wall(m, Vector3(x, 0, a), Vector3(x, 0, b), h, th, _m(holes, b - a, s))
func _deco(m: String, c: Vector3, size: Vector3, ry := 0.0, bev := 0.015) -> void: box(m, c, size, ry, false, bev)

## Bogen, der ein eckiges Loch oben rund macht. p = Mitte unten, w = Breite, h = Höhe des Lochs
func arch(m: String, p: Vector3, ry: float, w: float, h: float, th: float, rise := 0.9) -> void:
	var B := Basis(Vector3.UP, ry); var s := _st(m, p); var n := 14; var f := B * Vector3.BACK; var r := minf(rise, w * 0.5)
	var Y := func(t: float) -> float: return h - r + r * sqrt(maxf(0.0, 1.0 - t * t))
	for i in n:
		var t0 := -1.0 + 2.0 * i / n; var t1 := -1.0 + 2.0 * (i + 1) / n; var y0: float = Y.call(t0); var y1: float = Y.call(t1); var x0 := t0 * w * 0.5; var x1 := t1 * w * 0.5
		for k in [1.0, -1.0]:
			var o: Vector3 = f * th * 0.5 * k; quad(s, p + B * Vector3(x0, y0, 0) + o, p + B * Vector3(x1, y1, 0) + o, p + B * Vector3(x1, h + 0.02, 0) + o, p + B * Vector3(x0, h + 0.02, 0) + o, f * k, f * k, f * k, f * k, Color(0, 0, 0))
		var d := (B * Vector3(y1 - y0, -(x1 - x0), 0)).normalized()
		quad(s, p + B * Vector3(x0, y0, -th * 0.5), p + B * Vector3(x1, y1, -th * 0.5), p + B * Vector3(x1, y1, th * 0.5), p + B * Vector3(x0, y0, th * 0.5), d, d, d, d, Color(0, 0, 0))

## Holztür mit Bohlen, Beschlägen und Rahmen, nur Zierde. f = Blickrichtung nach außen
func door(p: Vector3, ry: float, w := 1.2, h := 2.3, m := "wood_b") -> void:
	var X := Transform3D(Basis(Vector3.UP, ry), p)
	for i in 5: _deco(m, X * Vector3((i - 2) * w / 5.0, h * 0.5, 0.05), Vector3(w / 5.0 - 0.012, h, 0.07), ry, 0.01)
	for y in [0.35, h * 0.5, h - 0.35]: _deco("steel", X * Vector3(0, y, 0.095), Vector3(w * 0.94, 0.07, 0.02), ry, 0.004)
	for x in [-1.0, 1.0]: _deco("stone", X * Vector3(x * (w * 0.5 + 0.13), h * 0.5, 0.05), Vector3(0.24, h + 0.02, 0.18), ry, 0.02)
	_deco("stone", X * Vector3(0, h + 0.14, 0.06), Vector3(w + 0.7, 0.28, 0.24), ry, 0.03); _deco("stone", X * Vector3(0, 0.05, 0.2), Vector3(w + 0.5, 0.12, 0.5), ry, 0.03)
	_ball("brass", X * Vector3(w * 0.34, h * 0.46, 0.13), 0.045)
## Fenster mit Läden, nur Zierde
func window(p: Vector3, ry: float, w := 1.0, h := 1.25, m := "wood_b", open := 1.0) -> void:
	var X := Transform3D(Basis(Vector3.UP, ry), p)
	_deco("pane", X * Vector3(0, 0, 0.012), Vector3(w, h, 0.02), ry, 0.002); _deco("stone", X * Vector3(0, -h * 0.5 - 0.07, 0.09), Vector3(w + 0.34, 0.13, 0.26), ry, 0.03); _deco("wood", X * Vector3(0, h * 0.5 + 0.07, 0.05), Vector3(w + 0.3, 0.14, 0.14), ry, 0.02)
	for x in [-w * 0.25, w * 0.25]: _deco("wood", X * Vector3(x, 0, 0.03), Vector3(0.04, h, 0.03), ry, 0.004)
	for x in [-1.0, 1.0]:
		var S := X * Transform3D(Basis(Vector3.UP, -x * (PI - 0.25) * open), Vector3(x * w * 0.5, 0, 0.05))
		box_mesh(_st(m, p), S * Transform3D(Basis(), Vector3(-x * w * 0.25, 0, 0)), Vector3(w * 0.5, h, 0.04), 0.008)
		for i in 7: box_mesh(_st(m, p), S * Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(-x * w * 0.25, -h * 0.40 + i * h * 0.134, -0.025)), Vector3(w * 0.42, h * 0.09, 0.012), 0.003)
## Holzgitter-Erker
func bay(p: Vector3, ry: float) -> void:
	var X := Transform3D(Basis(Vector3.UP, ry), p)
	_deco("wood", X * Vector3(0, -0.85, 0.42), Vector3(1.9, 0.14, 0.9), ry, 0.02); _deco("wood", X * Vector3(0, 0.95, 0.42), Vector3(2.0, 0.12, 1.0), ry, 0.02); _deco("pane", X * Vector3(0, 0, 0.02), Vector3(1.7, 1.7, 0.02), ry, 0.002)
	for i in 10: _deco("wood", X * Vector3(-0.86 + i * 0.191, 0.05, 0.82), Vector3(0.035, 1.72, 0.035), ry, 0.004)
	for i in 9: _deco("wood", X * Vector3(0, -0.72 + i * 0.19, 0.82), Vector3(1.76, 0.03, 0.03), ry, 0.004)
	for x in [-0.88, 0.88]:
		for i in 4: _deco("wood", X * Vector3(x, 0.05, 0.12 + i * 0.22), Vector3(0.035, 1.72, 0.035), ry, 0.004)
		for i in 9: _deco("wood", X * Vector3(x, -0.72 + i * 0.19, 0.42), Vector3(0.03, 0.03, 0.8), ry, 0.004)
		box_mesh(_st("wood", p), X * Transform3D(Basis(Vector3.RIGHT, 0.8), Vector3(x * 0.8, -1.12, 0.3)), Vector3(0.09, 0.8, 0.09), 0.01)
func awning(p: Vector3, ry: float, w: float, d: float, ms: Array) -> void:
	var X := Transform3D(Basis(Vector3.UP, ry), p); cloth(ms, X * Vector3(-w / 2, 0, 0.05), X * Vector3(w / 2, 0, 0.05), X * Vector3(w / 2, -0.55, d), X * Vector3(-w / 2, -0.55, d), 0.07, 10, 4)
	for x in [-w / 2, w / 2]: tube("wood", X * Vector3(x, -0.05, 0.05), X * Vector3(x, -0.6, d), 0.022); tube("steel", X * Vector3(x, -0.9, 0.05), X * Vector3(x, -0.58, d), 0.012, -1, false, 6)
	tube("wood", X * Vector3(-w / 2, -0.57, d), X * Vector3(w / 2, -0.57, d), 0.022)
	for i in 10: var q := X * Vector3(-w / 2 + (i + 0.5) * w / 10.0, -0.66, d + 0.01); _deco(ms[i % ms.size()], q, Vector3(w / 10.0 - 0.01, 0.17, 0.008), ry, 0.002)
func pot(p: Vector3, k := 1.0, m := "clay") -> void: lathe(m, p, [[0.0, 0.0], [0.13 * k, 0.0], [0.26 * k, 0.22 * k], [0.28 * k, 0.38 * k], [0.20 * k, 0.60 * k], [0.12 * k, 0.70 * k], [0.16 * k, 0.78 * k], [0.13 * k, 0.78 * k], [0.09 * k, 0.70 * k], [0.0, 0.66 * k]], 20)
func rug(p: Vector3, ry: float, a := "cl_r", b := "cl_w", c := "cl_b", sz := Vector2(1.7, 2.6), hang := false) -> void:
	var t := Vector3(PI / 2, 0, 0) if hang else Vector3.ZERO; var X := Transform3D(Basis(Vector3.UP, ry) * Basis(Vector3.RIGHT, t.x), p); var i := 0
	for q in [[a, 1.0, 1.0], [b, 0.88, 0.92], [a, 0.82, 0.88], [c, 0.55, 0.72], [b, 0.46, 0.66], [a, 0.40, 0.62], [c, 0.18, 0.40]]:
		box_mesh(_st(q[0], p), X * Transform3D(Basis(), Vector3(0, 0.006 + i * 0.003, 0)), Vector3(sz.x * q[1], 0.012, sz.y * q[2]), 0.002); i += 1
## Lampe aus Messing mit Glas
func lantern(p: Vector3, e := 2.6, chain := 0.5) -> void:
	tube("steel", p + Vector3.UP * (0.24 + chain), p + Vector3.UP * 0.22, 0.008, -1, false, 6); lathe("brass", p, [[0.0, -0.22], [0.05, -0.2], [0.10, -0.16], [0.10, -0.13]], 12); lathe("brass", p, [[0.11, 0.13], [0.09, 0.16], [0.03, 0.24], [0.0, 0.25]], 12)
	for i in 6: var a := TAU * i / 6; var o := Vector3(cos(a), 0, sin(a)) * 0.095; tube("brass", p + o - Vector3.UP * 0.14, p + o + Vector3.UP * 0.14, 0.007, -1, false, 5)
	var g := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = 0.075; c.bottom_radius = 0.075; c.height = 0.25; g.mesh = c; g.material_override = glow(Color(1.0, 0.62, 0.25), 5.0); g.position = p; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(g)
	_lamp(p - Vector3.UP * 0.1, Color(1.0, 0.64, 0.32), e, 8.0, false)

var _frond: ArrayMesh
func palm(p: Vector3, h := 6.5, lean := 0.8) -> void:
	var a := rng.randf() * TAU; var o := p; var top := p
	for i in range(1, 11):
		var t := i / 10.0; top = p + Vector3(cos(a), 0, sin(a)) * lean * t * t + Vector3.UP * h * t; tube("wood", o, top, lerpf(0.21, 0.13, (i - 1) / 10.0) * 1.08, lerpf(0.21, 0.13, t), false, 14); o = top
	collider(Transform3D(Basis(), p + Vector3.UP * 1.5), Vector3(0.36, 3.0, 0.36)); lathe("wood", top - Vector3.UP * 0.25, [[0.12, 0.0], [0.24, 0.15], [0.2, 0.4], [0.0, 0.55]], 12)
	if _frond == null: _frond = _make_frond()
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = _frond; mm.instance_count = 26
	for i in 26:
		var up := lerpf(0.75, -0.75, i / 25.0) + rng.randf_range(-0.1, 0.1); mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, i * 2.4 + rng.randf() * 0.3) * Basis(Vector3.RIGHT, -up) * Basis().scaled(Vector3.ONE * rng.randf_range(0.85, 1.1)), top + Vector3.UP * 0.1))
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; add_child(mi)
	var m := StandardMaterial3D.new(); m.albedo_color = Color(0.13, 0.20, 0.055); m.roughness = 0.55; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.backlight_enabled = true; m.backlight = Color(0.16, 0.22, 0.04); mi.material_override = m
func _make_frond() -> ArrayMesh:
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var P := func(t: float) -> Vector3: return Vector3(0, 0.55 * t - 1.35 * t * t, 2.7 * t)
	for i in 34:
		var t := 0.10 + 0.9 * i / 34.0; var c: Vector3 = P.call(t); var f: Vector3 = (P.call(t + 0.02) - c).normalized(); var L := 0.62 * sin(PI * clampf(t * 0.86 + 0.12, 0, 1)) + 0.06
		for sd in [-1.0, 1.0]:
			var d = (Vector3(sd, -0.42 - t * 0.3, 0) + f * 0.75).normalized(); var w = f * 0.026; var n = d.cross(f).normalized() * -sd; var e: Vector3 = c + d * L + Vector3.DOWN * L * 0.18; var md: Vector3 = c + d * L * 0.5
			for v in [c - w, md + w * 1.3, c + w, c - w, md - w * 1.3, md + w * 1.3, md - w * 1.3, e, md + w * 1.3]: s.set_normal(n); s.add_vertex(v)
		var c2: Vector3 = P.call(t + 0.9 / 34.0)
		for v in [c + Vector3.RIGHT * 0.022, c2 + Vector3.RIGHT * 0.018, c - Vector3.RIGHT * 0.022, c - Vector3.RIGHT * 0.022, c2 + Vector3.RIGHT * 0.018, c2 - Vector3.RIGHT * 0.018]: s.set_normal(Vector3.UP); s.add_vertex(v)
	return s.commit()

## Flachdach mit Brüstung, Tank, Schüssel, Klimagerät. y = Oberkante
func roof(x0: float, x1: float, z0: float, z1: float, y: float, m: String, solid := true, par := 0.55) -> void:
	var c := Vector3((x0 + x1) / 2, y - 0.1, (z0 + z1) / 2); box("pave", c, Vector3(x1 - x0, 0.2, z1 - z0), 0, solid, 0.02); occluder(c, Vector3(x1 - x0 - 0.4, 0.15, z1 - z0 - 0.4))
	if par > 0:
		for q in [[Vector3(c.x, y + par / 2, z0), Vector3(x1 - x0 + 0.44, par, 0.44)], [Vector3(c.x, y + par / 2, z1), Vector3(x1 - x0 + 0.44, par, 0.44)], [Vector3(x0, y + par / 2, c.z), Vector3(0.44, par, z1 - z0 - 0.4)], [Vector3(x1, y + par / 2, c.z), Vector3(0.44, par, z1 - z0 - 0.4)]]: _deco(m, q[0], q[1], 0, 0.04)
func vigas(x0: float, x1: float, z: float, y: float, f: float) -> void:
	var n := int((x1 - x0) / 1.1)
	for i in n: var x := lerpf(x0 + 0.5, x1 - 0.5, i / float(maxi(1, n - 1))); tube("wood", Vector3(x, y, z - f * 0.1), Vector3(x, y, z + f * 0.55), 0.07, -1, true, 10)
func vigas_z(z0: float, z1: float, x: float, y: float, f: float) -> void:
	var n := int((z1 - z0) / 1.1)
	for i in n: var z := lerpf(z0 + 0.5, z1 - 0.5, i / float(maxi(1, n - 1))); tube("wood", Vector3(x - f * 0.1, y, z), Vector3(x + f * 0.55, y, z), 0.07, -1, true, 10)
func tank(p: Vector3) -> void:
	for i in 4: var a := PI / 4 + i * PI / 2; _deco("steel", p + Vector3(cos(a) * 0.5, 0.35, sin(a) * 0.5), Vector3(0.06, 0.7, 0.06))
	lathe("white", p, [[0.0, 0.7], [0.62, 0.7], [0.64, 0.75], [0.64, 1.75], [0.5, 1.95], [0.2, 2.02], [0.2, 2.1], [0.0, 2.1]], 24)
func dish(p: Vector3, ry: float) -> void:
	tube("steel", p, p + Vector3.UP * 0.9, 0.03); var B := Basis(Vector3.UP, ry) * Basis(Vector3.RIGHT, -0.7); var s := _st("white", p); var c := p + Vector3.UP * 0.95
	for i in 20:
		for j in 4:
			var P := func(k: int, l: int) -> Vector3: var a := TAU * k / 20; var r := 0.45 * l / 4.0; return c + B * Vector3(cos(a) * r, sin(a) * r, r * r * 0.55)
			var q := [P.call(i, j), P.call(i + 1, j), P.call(i + 1, j + 1), P.call(i, j + 1)]; var n := B * Vector3.BACK
			quad(s, q[0], q[1], q[2], q[3], n, n, n, n, Color(0, 0, 0)); quad(s, q[0], q[1], q[2], q[3], -n, -n, -n, -n, Color(0, 0, 0))

# ---------------------------------------------------------------- Boden und Rand
func _soil() -> void:
	for gx in range(-4, 4):
		for gz in range(-4, 4):
			var c := Vector3(gx * 20 + 10, 0, gz * 20 + 10); var n := Vector3.UP
			quad(_st("sand", c), c + Vector3(-10, 0, -10), c + Vector3(10, 0, -10), c + Vector3(10, 0, 10), c + Vector3(-10, 0, 10), n, n, n, n, Color(0, 0, 0))
	collider(Transform3D(Basis(), Vector3(0, -0.5, 0)), Vector3(160, 1, 160))
	box("pave", Vector3(0, 0.005, 0), Vector3(19.4, 0.03, 27), 0, false, 0.01)
	for s in [-1.0, 1.0]: box("pave", Vector3(0, 0.005, s * 21), Vector3(3.9, 0.03, 15), 0, false, 0.01); box("stone", Vector3(20.6, 0.05, s * 22), Vector3(0.9, 0.12, 13), 0, false, 0.03)
	box("stone", Vector3(20.6, 0.05, 0), Vector3(0.9, 0.12, 16), 0, false, 0.03); box("stone", Vector3(33.5, 0.05, 0), Vector3(0.9, 0.12, 90), 0, false, 0.03)

const WM := ["wall1", "wall2", "wall3", "wall4", "wall1", "wall3"]
const SM := ["wood_b", "wood_g", "wood", "wood_b"]
## Geschlossene Häuserzeile am Kartenrand. f = +1 blickt nach +x
func _row(xw: float, f: float, seed_: int) -> void:
	var g := RandomNumberGenerator.new(); g.seed = seed_; var z := -46.0; var i := 0; var ry := PI / 2 if f > 0 else -PI / 2
	while z < 45.5:
		var L := minf(g.randf_range(7.5, 11.0), 46.0 - z); if 46.0 - z - L < 4.0: L = 46.0 - z
		var h := g.randf_range(5.4, 9.0); var m: String = WM[(i + seed_) % WM.size()]; var off := g.randf_range(0.0, 0.5); var x := xw - f * off
		box(m, Vector3(x - f * 3.0, h / 2, z + L / 2), Vector3(6.0, h, L - 0.02), 0, true, 0.03); occluder(Vector3(x - f * 3.0, h / 2, z + L / 2), Vector3(5.8, h, L))
		_deco(m, Vector3(x - f * 0.05, h + 0.2, z + L / 2), Vector3(0.44, 0.44, L), 0, 0.05); vigas_z(z, z + L, x, h - 0.55, f)
		var n := maxi(2, int(L / 3.0)); var dz := g.randi() % n; var sm: String = SM[g.randi() % 4]
		for k in n:
			var q := Vector3(x, 0, z + (k + 0.5) * L / n)
			if k == dz: door(q, ry, 1.25, 2.35, sm)
			elif g.randf() < 0.45: _shop(q, ry, minf(2.4, L / n - 0.5), g)
			else: window(q + Vector3.UP * 1.65, ry, 1.0, 1.2, sm, g.randf_range(0.55, 1.0))
			if h > 5.6:
				if g.randf() < 0.22: bay(q + Vector3.UP * 4.1, ry)
				else: window(q + Vector3.UP * 4.1, ry, 0.95, 1.3, sm, g.randf_range(0.3, 1.0))
			if h > 8.2: window(q + Vector3.UP * 6.9, ry, 0.9, 1.1, sm, 1.0)
		if g.randf() < 0.6: prop("exterior_aircon_unit", Vector3(x + f * 0.05, 3.0, z + L * 0.5), ry, "exterior_aircon_unit_rusted", 1.0, false)
		if g.randf() < 0.7: pipe("steel", [Vector3(x + f * 0.08, h - 0.2, z + L - 0.35), Vector3(x + f * 0.08, 0.2, z + L - 0.35)], 0.045)
		if g.randf() < 0.6: tank(Vector3(x - f * 2.0, h, z + L * 0.35))
		if g.randf() < 0.6: dish(Vector3(x - f * 1.0, h + 0.2, z + L * 0.7), g.randf() * 6)
		z += L; i += 1
func _shop(q: Vector3, ry: float, w: float, g: RandomNumberGenerator) -> void:
	var X := Transform3D(Basis(Vector3.UP, ry), q); _deco("shutter", X * Vector3(0, 1.25, 0.03), Vector3(w, 2.5, 0.06), ry, 0.01); _deco("steel", X * Vector3(0, 2.62, 0.1), Vector3(w + 0.2, 0.3, 0.25), ry, 0.02)
	awning(X * Vector3(0, 3.15, 0.0), ry, w + 0.5, 1.35, [["cl_r", "cl_w"], ["cl_g", "cl_w"], ["cl_b", "cl_w"], ["cl_o", "cl_w"]][g.randi() % 4])

func _rim() -> void:
	_row(-34.0, 1.0, 5); _row(34.0, -1.0, 9)
	for s in [-1.0, 1.0]:
		collider(Transform3D(Basis(), Vector3(0, 12, s * HZ)), Vector3(2 * HX, 20, 0.4)); collider(Transform3D(Basis(), Vector3(s * 34.4, 12, 0)), Vector3(0.4, 20, 2 * HZ))
		wall("stone", Vector3(-34, 0, s * 45.8), Vector3(34, 0, s * 45.8), 5.2, 0.8, [], "wall1", 1.2)
		for i in 23: _deco("stone", Vector3(-33 + i * 3.0, 5.55, s * 45.8), Vector3(1.4, 0.7, 0.85), 0, 0.06)
		for x in [-20.0, 0.0, 20.0]: box("stone", Vector3(x - 3.0, 3.2, s * 45.2), Vector3(1.4, 6.4, 1.6), 0, true, 0.06); box("stone", Vector3(x + 3.0, 3.2, s * 45.2), Vector3(1.4, 6.4, 1.6), 0, true, 0.06)
		var ry := PI if s > 0 else 0.0; box("wood", Vector3(0, 2.0, s * 45.35), Vector3(4.6, 4.0, 0.2), 0, true, 0.02); arch("stone", Vector3(0, 0, s * 45.2), ry, 4.6, 4.6, 0.7, 1.6)
		for i in 9: _deco("steel", Vector3(-2.0 + i * 0.5, 2.0, s * 45.2), Vector3(0.06, 4.0, 0.04)); 
		rug(Vector3(-6.5, 3.0, s * 45.36), ry, "cl_r", "cl_w", "cl_b", Vector2(2.0, 3.2), true); rug(Vector3(6.5, 3.0, s * 45.36), ry, "cl_b", "cl_o", "cl_r", Vector2(2.0, 3.2), true)

# ---------------------------------------------------------------- Marktplatz
func _stall(p: Vector3, ry: float, ms: Array, k := 0) -> void:
	var X := Transform3D(Basis(Vector3.UP, ry), p)
	for x in [-1.3, 1.3]: for z in [-0.75, 0.75]: tube("wood", X * Vector3(x, 0, z), X * Vector3(x, 2.35 + (0.3 if z < 0 else 0.0), z), 0.045)
	cloth(ms, X * Vector3(-1.5, 2.72, -0.95), X * Vector3(1.5, 2.72, -0.95), X * Vector3(1.5, 2.34, 1.15), X * Vector3(-1.5, 2.34, 1.15), 0.10, 10, 5)
	for i in 10: _deco(ms[i % ms.size()], X * Vector3(-1.35 + i * 0.3, 2.24, 1.16), Vector3(0.29, 0.2, 0.01), ry, 0.002)
	box("wood", X * Vector3(0, 0.5, 0.1), Vector3(2.7, 1.0, 1.1), ry, true, 0.02); _deco(ms[0], X * Vector3(0, 0.62, 0.665), Vector3(2.72, 0.74, 0.02), ry, 0.003)
	for i in 5:
		var q := X * Vector3(-1.05 + i * 0.52, 1.0, 0.12)
		if (i + k) % 3 == 0: pot(q, 0.42); continue
		_deco("wood", q + Vector3.UP * 0.07, Vector3(0.46, 0.14, 0.62), ry, 0.01); var fm: String = ["cl_o", "cl_r", "cl_g", "clay"][(i + k) % 4]
		for a in 12: _ball(fm, q + Basis(Vector3.UP, ry) * Vector3(-0.15 + (a % 3) * 0.15, 0.17 + 0.03 * ((a * 7) % 3), -0.21 + (a / 3) * 0.14), 0.065)
func _market() -> void:
	# Brunnen
	lathe("stone", Vector3.ZERO, [[2.35, 0.0], [2.35, 0.14], [2.05, 0.14], [2.05, 0.72], [2.18, 0.76], [2.18, 0.90], [1.78, 0.90], [1.78, 0.5]], 32); lathe("water", Vector3(0, 0.62, 0), [[1.85, 0.0], [0.0, 0.0001]], 32)
	lathe("stone", Vector3.ZERO, [[0.5, 0.0], [0.5, 0.9], [0.36, 1.0], [0.30, 1.9], [0.42, 2.05], [1.0, 2.35], [1.08, 2.5], [0.95, 2.5], [0.3, 2.42], [0.22, 2.9], [0.30, 3.0], [0.0, 3.25]], 28)
	kind = "concrete"
	for i in 4: collider(Transform3D(Basis(Vector3.UP, i * PI / 4), Vector3(0, 0.45, 0)), Vector3(4.2, 0.9, 1.75))
	collider(Transform3D(Basis(), Vector3(0, 1.6, 0)), Vector3(0.75, 3.2, 0.75))
	for s in [-1.0, 1.0]:
		var R: float = 0.0 if s > 0 else PI
		_stall(Vector3(-5.8, 0, 5.4 * s), PI / 2 - 0.1 * s, ["cl_r", "cl_w"], 0); _stall(Vector3(5.9, 0, 6.2 * s), -PI / 2 + 0.12 * s, ["cl_b", "cl_w"], 1); _stall(Vector3(1.2, 0, 9.6 * s), R + 0.06, ["cl_o", "cl_w"], 2); _stall(Vector3(-7.6, 0, 12.0 * s), PI / 2 + 0.3 * s, ["cl_g", "cl_w"], 3)
		# Sonnensegel über dem Platz
		cloth(["cl_w"], Vector3(-9.8, 5.9, 3.0 * s), Vector3(-3.0, 5.0, 2.0 * s), Vector3(-2.6, 5.2, 7.8 * s), Vector3(-9.8, 5.7, 8.4 * s), 0.5, 8, 6); cloth(["cl_o"], Vector3(9.8, 4.6, 7.2 * s), Vector3(3.6, 5.2, 7.4 * s), Vector3(3.2, 5.0, 2.6 * s), Vector3(9.8, 4.7, 2.0 * s), 0.45, 8, 6)
		for q in [Vector3(-2.8, 0, 7.9 * s), Vector3(3.4, 0, 2.4 * s)]: tube("wood", q, q + Vector3.UP * 5.2, 0.075, 0.06, true, 12); collider(Transform3D(Basis(), q + Vector3.UP * 1.5), Vector3(0.18, 3, 0.18))
		cable(Vector3(-2.8, 5.1, 7.9 * s), Vector3(3.4, 5.1, 7.4 * s), 0.35, 0.012); cable(Vector3(3.4, 5.1, 2.4 * s), Vector3(-3.0, 5.0, 2.0 * s), 0.3, 0.012)
		for q in [Vector3(0.2, 4.1, 7.6 * s), Vector3(0.0, 4.15, 2.2 * s)]: lantern(q, 2.4, 0.45)
		for q in [[8.6, 10.8, 1.1], [8.0, 11.4, 0.7], [-9.0, 9.5, 0.9], [-3.6, 13.0, 1.2], [9.2, 0.0, 1.0]]: pot(Vector3(q[0], 0, q[1] * s), q[2])
		prop("wooden_military_crate", Vector3(4.6, 0, 11.8 * s), 0.3, "", 1.35); prop("wooden_crate_02", Vector3(-3.0, 0, 11.2 * s), 0.2, "", 1.3); prop("industrial_storage_cart", Vector3(8.4, 0, 14.0 * s), 0.9)
		palm(Vector3(-4.2, 0, 15.2 * s), 6.8, 0.9); palm(Vector3(8.8, 0, 13.0 * s) if s > 0 else Vector3(9.0, 0, -12.6), 5.8, -0.7)
		for q in [[-1.0, 0.31, 9.4], [2.8, 0.2, 10.6]]: prop("plastic_monobloc_chair_01", Vector3(q[0] - 2.0, 0, (q[2] + 2.0) * s), q[1] * 8, "", 1.0, false)

# ---------------------------------------------------------------- Teehaus: zwei Etagen, Fenster zum Markt
func _teahouse() -> void:
	var x0 := -24.0; var x1 := -10.0; var H := 6.9
	box("tiles", Vector3(-17, 0.02, 0), Vector3(13.8, 0.06, 17.8), 0, false, 0.01)
	var up := [[2.0, 4.4, F + 0.95, F + 2.45], [7.7, 10.3, F + 0.95, F + 2.45], [13.6, 16.0, F + 0.95, F + 2.45]]
	wall("wall1", Vector3(x1, 0, -9), Vector3(x1, 0, 9), H, 0.4, [[7.4, 10.6, 0, 2.9], [2.2, 4.4, 1.0, 2.4], [13.6, 15.8, 1.0, 2.4]] + up)
	wall("wall1", Vector3(x0, 0, -9), Vector3(x0, 0, 9), H, 0.4, [[7.8, 10.2, 0, 2.7], [2.0, 3.6, F + 1, F + 2.3], [14.4, 16.0, F + 1, F + 2.3]])
	for s in [-1.0, 1.0]:
		wall("wall1", Vector3(x0, 0, 9.0 * s), Vector3(x1, 0, 9.0 * s), H, 0.4, [[9.4, 11.4, 0, 2.6], [3.4, 5.2, 1.1, 2.4], [5.2, 7.4, F + 1.0, F + 2.4], [10.0, 12.2, F + 1.0, F + 2.4]])
		arch("wall1", Vector3(-13.6, 0, 9.0 * s), 0, 2.0, 2.6, 0.42, 0.55)
		# Treppen links und rechts der Gassentür
		ramp_stairs("stone", Vector3(-22.75, 0.05, 1.5 * s), Vector3(-22.75, F, 6.9 * s), 1.7)
		box("wood", Vector3(-22.7, F - 0.1, 7.85 * s), Vector3(2.2, 0.2, 1.9), 0, true, 0.01)
		railing(Vector3(-21.6, F, 1.25 * s), Vector3(-21.6, F, 6.85 * s)); railing(Vector3(-23.7, F, 1.25 * s), Vector3(-21.7, F, 1.25 * s))
		for i in 3: tube("wood", Vector3(-20.4 + i * 4.2, 0, 4.3 * s), Vector3(-20.4 + i * 4.2, F - 0.3, 4.3 * s), 0.11, 0.10, false, 14); collider(Transform3D(Basis(), Vector3(-20.4 + i * 4.2, 1.6, 4.3 * s)), Vector3(0.22, 3.2, 0.22))
		_deco("wood", Vector3(-16.2, F - 0.32, 4.3 * s), Vector3(11.4, 0.24, 0.22))
		rug(Vector3(-13.2, 0.05, 5.4 * s), 0.1); rug(Vector3(-17.4, 0.05, 6.3 * s), 1.5, "cl_b", "cl_o", "cl_r"); rug(Vector3(-15.0, F + 0.01, 5.0 * s), 0.3, "cl_g", "cl_w", "cl_r")
		prop("wooden_table_02", Vector3(-13.2, 0.06, 5.4 * s), 0.1, "", 1.15); prop("wooden_table_02", Vector3(-17.2, 0.06, 6.4 * s), 1.4, "", 1.15); prop("wooden_table_02", Vector3(-12.2, F + 0.01, 6.6 * s), 1.6, "", 1.1)
		prop("painted_wooden_bench", Vector3(-13.3, 0.06, 6.7 * s), PI, "", 1.0, false); prop("painted_wooden_bench", Vector3(-20.8, 0.06, 8.3 * s), PI if s > 0 else 0.0, "", 1.0, false)
		for q in [[-12.9, 0.98, 5.3], [-13.5, 0.98, 5.5], [-17.2, 0.98, 6.5]]: pot(Vector3(q[0], q[1], q[2] * s), 0.22, "brass")
		pot(Vector3(-10.8, 0.05, 7.9 * s), 1.1); pot(Vector3(-20.9, F, 7.9 * s), 0.9)
		rug(Vector3(-15.8, 1.75, 8.77 * s), 0 if s < 0 else PI, "cl_r", "cl_o", "cl_g", Vector2(1.5, 2.1), true)
		lantern(Vector3(-14.0, 2.55, 5.6 * s), 3.0, 0.4); lantern(Vector3(-18.5, 2.55, 3.0 * s), 3.0, 0.4); lantern(Vector3(-15.0, F + 2.4, 4.0 * s), 3.0, 0.6)
		for q in [2.2, 4.4]: pass
		window(Vector3(-9.79, 5.4, 6.2 * s), PI / 2, 0.01, 0.01) if false else null
		awning(Vector3(-9.8, 2.95, 5.8 * s), PI / 2, 3.0, 1.3, ["cl_r", "cl_w"]); vigas(x0, x1, 9.0 * s, H - 0.5, s)
		sign_(Vector3(-13.6, 3.0, 9.24 * s), 0 if s > 0 else PI, Vector2(1.7, 0.5), "TEEHAUS", Color(0.05, 0.22, 0.26), Color(0.95, 0.85, 0.6), 90)
	arch("wall1", Vector3(x1, 0, 0), PI / 2, 3.2, 2.9, 0.42, 1.0); arch("wall1", Vector3(x0, 0, 0), PI / 2, 2.4, 2.7, 0.42, 0.7)
	sign_(Vector3(-9.76, 3.35, 0), PI / 2, Vector2(2.6, 0.62), "TEEHAUS", Color(0.05, 0.22, 0.26), Color(0.95, 0.85, 0.6), 120); vigas_z(-9, 9, x1, H - 0.5, 1.0); vigas_z(-9, 9, x0, H - 0.5, -1.0)
	# Obergeschoss und Dach
	box("wood", Vector3(-15.9, F - 0.1, 0), Vector3(11.4, 0.2, 17.6), 0, true, 0.01); box("wood", Vector3(-22.7, F - 0.1, 0), Vector3(2.2, 0.2, 2.4), 0, true, 0.01)
	for i in 14: _deco("wood", Vector3(-15.9, F - 0.27, -8.4 + i * 1.29), Vector3(11.6, 0.16, 0.12))
	roof(x0, x1, -9, 9, H + 0.1, "wall1"); tank(Vector3(-21, H + 0.1, -5)); dish(Vector3(-12, H + 0.1, 6.5), 2.0); dish(Vector3(-20.0, H + 0.1, 4), 1.2)
	lathe("wall2", Vector3(-17.0, H + 0.1, 0), [[2.9, 0.0], [2.9, 0.9], [2.7, 0.95], [2.62, 1.6], [2.2, 2.6], [1.4, 3.35], [0.5, 3.75], [0.0, 3.85]], 32); lathe("brass", Vector3(-17.0, H + 3.9, 0), [[0.05, 0.0], [0.16, 0.2], [0.05, 0.42], [0.10, 0.6], [0.0, 0.95]], 12)
	# Theke in der Mitte unten, Deckung oben
	box("wood", Vector3(-18.6, 0.58, 0), Vector3(0.8, 1.1, 4.2), 0, true, 0.03); _deco("stone", Vector3(-18.6, 1.16, 0), Vector3(1.0, 0.07, 4.4), 0, 0.02); for i in 5: pot(Vector3(-18.6, 1.2, -1.7 + i * 0.8), 0.28, "brass" if i % 2 else "clay")
	box("wood", Vector3(-16.4, F + 0.5, 0), Vector3(0.6, 1.0, 3.0), 0, true, 0.03)

# ---------------------------------------------------------------- Karawanserei: Bögen zu beiden Seiten, Dach über Außentreppen
func _garage() -> void:
	var y := 4.3; var hl := []
	for z in [1.7, 6.5, 11.3]: hl.append([z, z + 3.0, 0, 3.1])
	box("pave", Vector3(15, 0.02, 0), Vector3(9.8, 0.06, 15.8), 0, false, 0.01)
	for x in [10.0, 20.0]:
		wall("stone", Vector3(x, 0, -8), Vector3(x, 0, 8), y - 0.1, 0.5, hl); for z in [-4.8, 0.0, 4.8]: arch("stone", Vector3(x, 0, z), PI / 2, 3.0, 3.1, 0.52, 1.5)
		vigas_z(-8, 8, x, y - 0.45, 1.0 if x > 15 else -1.0)
	for s in [-1.0, 1.0]:
		wall("stone", Vector3(10, 0, 8.0 * s), Vector3(20, 0, 8.0 * s), y - 0.1, 0.5, [[2.0, 4.0, 0, 2.5], [5.4, 6.8, 1.2, 2.5]]); arch("stone", Vector3(13.0, 0, 8.0 * s), 0, 2.0, 2.5, 0.52, 0.6)
		ramp_stairs("stone", Vector3(18.7, 0.03, 14.6 * s), Vector3(18.7, y, 8.2 * s), 1.7); box("wall2", Vector3(18.7, 1.0, 9.3 * s), Vector3(1.6, 2.0, 1.4), 0, true, 0.02)
		# Brüstung mit Lücke an der Treppe
		box("wall1", Vector3(13.7, y + 0.5, 8.0 * s), Vector3(7.8, 1.0, 0.45), 0, true, 0.04); box("wall1", Vector3(19.9, y + 0.5, 8.0 * s), Vector3(0.65, 1.0, 0.45), 0, true, 0.04)
		for x in [12.3, 17.7]: lathe("stone", Vector3(x, 0.03, 2.4 * s), [[0.36, 0.0], [0.36, 0.2], [0.26, 0.3], [0.24, 2.9], [0.38, 3.2], [0.42, 3.4], [0.42, 4.15]], 20); collider(Transform3D(Basis(), Vector3(x, 2, 2.4 * s)), Vector3(0.5, 4, 0.5))
		lantern(Vector3(15, 2.9, 4.8 * s), 3.0, 1.0); prop("wooden_military_crate", Vector3(15.4, 0.05, 3.2 * s), 0.4 * s, "", 1.35); prop("old_military_crate", Vector3(15.4, 0.65, 3.2 * s), 0.2, "", 1.0, false); prop("barrel_03", Vector3(18.8, 0.05, 6.6 * s), 1.0); prop("cement_bag", Vector3(11.0, 0.05, 7.0 * s), 0.4, "", 1.1, false); prop("cement_bag", Vector3(11.1, 0.2, 7.05 * s), 0.9, "", 1.1, false)
		pot(Vector3(11.0, 0.05, 2.4 * s), 1.2); rug(Vector3(15.0, 0.05, 6.4 * s), 1.5, "cl_o", "cl_w", "cl_r")
		# Dachdeckung
		box("stone", Vector3(13.0, y + 0.55, 3.4 * s), Vector3(2.2, 1.1, 0.4), 0.0, true, 0.04); prop("wooden_crate_02", Vector3(17.6, y, 4.4 * s), 0.3, "", 1.4)
	for x in [10.0, 20.0]:
		for z in [-5.4, 0.0, 5.4]: box("wall1", Vector3(x, y + 0.5, z), Vector3(0.45, 1.0, 3.6), 0, true, 0.04)
		for z in [-2.7, 2.7]: box("wall1", Vector3(x, y + 0.2, z), Vector3(0.40, 0.4, 1.9), 0, true, 0.04)
	roof(10, 20, -8, 8, y, "wall1", true, 0.0); box("wall2", Vector3(15, y + 0.9, 0), Vector3(1.6, 1.8, 1.6), 0, true, 0.05); door(Vector3(15, y, 0.8), 0, 0.9, 1.65, "wood_g"); _deco("wall2", Vector3(15, y + 1.85, 0), Vector3(1.9, 0.12, 1.9), 0, 0.03); tank(Vector3(12.2, y, -5.9)); dish(Vector3(15.5, y + 1.8, 0.2), 4.0)

# ---------------------------------------------------------------- Häuser vor den Startzonen
func _blocks() -> void:
	for s in [-1.0, 1.0]:
		# Tor in der Mitte
		var zc: float = 21.0 * s; var H := 6.6
		for q in [-4.3, 4.3]:
			box("wall2", Vector3(q, H / 2, zc), Vector3(4.4, H, 8.0), 0, true, 0.03); occluder(Vector3(q, H / 2, zc), Vector3(4.2, H, 7.8))
		box("wall2", Vector3(0, 5.1, zc), Vector3(4.24, 3.0, 8.0), 0, true, 0.005)
		for f in [-1.0, 1.0]:
			var zf: float = zc + f * 4.0; var ry := 0.0 if f > 0 else PI; arch("stone", Vector3(0, 0, zf), 0, 4.2, 3.62, 0.3, 1.9)
			for x in [-2.35, 2.35]: _deco("stone", Vector3(x, 1.8, zf), Vector3(0.5, 3.6, 0.36), 0, 0.03)
			_deco("stone", Vector3(0, 3.8, zf), Vector3(5.3, 0.36, 0.4), 0, 0.04); window(Vector3(-4.3, 1.7, zf + f * 0.01), ry, 1.1, 1.3, "wood_g", 0.9); door(Vector3(4.3, 0, zf + f * 0.01), ry, 1.2, 2.3, "wood_g"); bay(Vector3(0, 5.2, zf + f * 0.01), ry); for x in [-4.4, 4.4]: window(Vector3(x, 4.8, zf + f * 0.01), ry, 1.0, 1.4, "wood_g", 0.8)
			vigas(-6.4, 6.4, zf, H - 0.45, f)
		for x in [-6.51, 6.51]: for z in [-2.0, 2.0]: window(Vector3(x, 4.6, zc + z), PI / 2 if x > 0 else -PI / 2, 1.0, 1.3, "wood_g", 0.7)
		_deco("wall2", Vector3(0, H + 0.2, zc), Vector3(13.4, 0.4, 8.4), 0, 0.06); _deco("pave", Vector3(0, H + 0.38, zc), Vector3(12.6, 0.08, 7.6)); lantern(Vector3(0, 2.7, zc), 3.0, 0.7); tank(Vector3(-4, H + 0.4, zc + 1.5)); dish(Vector3(4.5, H + 0.4, zc - 1), 3.0)
		lathe("wall1", Vector3(0, H + 0.4, zc), [[1.8, 0.0], [1.8, 0.4], [1.65, 0.9], [1.1, 1.6], [0.4, 1.95], [0.0, 2.0]], 24)
		# Wohnhaus links
		var L := 13.0; box("tiles", Vector3(-18, 0.02, 20.5 * s), Vector3(11.8, 0.06, 12.8), 0, false, 0.01)
		_wz("wall3", -12.0, 14, 27, s, 3.7, [[5.4, 7.4, 0, 2.5], [1.6, 3.4, 1.05, 2.4], [9.4, 11.4, 1.05, 2.4]]); _wz("wall3", -24.0, 14, 27, s, 3.7, [[3.0, 5.0, 0, 2.5], [8.6, 10.4, 1.05, 2.4]])
		wall("wall3", Vector3(-24, 0, 14 * s), Vector3(-12, 0, 14 * s), 3.7, 0.4, [[7.0, 9.0, 0, 2.5], [2.2, 4.4, 1.05, 2.4]]); wall("wall3", Vector3(-24, 0, 27 * s), Vector3(-12, 0, 27 * s), 3.7, 0.4, [[2.4, 4.4, 0, 2.5], [7.2, 9.6, 1.05, 2.4]])
		arch("wall3", Vector3(-12, 0, 20.4 * s), PI / 2, 2.0, 2.5, 0.42, 0.5); arch("wall3", Vector3(-16, 0, 14 * s), 0, 2.0, 2.5, 0.42, 0.5); arch("wall3", Vector3(-24, 0, 18.0 * s), PI / 2, 2.0, 2.5, 0.42, 0.5); arch("wall3", Vector3(-20.6, 0, 27 * s), 0, 2.0, 2.5, 0.42, 0.5)
		roof(-24, -12, minf(14 * s, 27 * s), maxf(14 * s, 27 * s), 3.9, "wall3"); vigas(-24, -12, 14 * s, 3.3, -s); vigas(-24, -12, 27 * s, 3.3, s); vigas_z(minf(14 * s, 27 * s), maxf(14 * s, 27 * s), -12, 3.3, 1.0)
		wall("wall2", Vector3(-18.2, 0, minf(14.2 * s, 20.6 * s)), Vector3(-18.2, 0, maxf(14.2 * s, 20.6 * s)), 3.6, 0.2, _m([[3.4, 5.0, 0, 2.3]], 6.4, s))
		prop("wooden_table_02", Vector3(-14.6, 0.05, 17.0 * s), 0.3, "", 1.2); prop("metal_office_desk", Vector3(-21.4, 0.05, 24.0 * s), 1.4); rug(Vector3(-15.0, 0.05, 23.6 * s), 0.2, "cl_b", "cl_w", "cl_r", Vector2(2.2, 3.2)); rug(Vector3(-23.77, 1.7, 22.0 * s), PI / 2, "cl_r", "cl_w", "cl_g", Vector2(1.5, 2.2), true); pot(Vector3(-12.9, 0.05, 26.0 * s), 1.1); prop("cardboard_box_01", Vector3(-19.0, 0.05, 25.8 * s), 0.4, "", 1.3); lantern(Vector3(-15.2, 2.7, 20.0 * s), 3.0, 0.6); lantern(Vector3(-21.4, 2.7, 17.0 * s), 2.6, 0.6)
		tank(Vector3(-22, 3.9, 25 * s)); dish(Vector3(-13.5, 3.9, 16 * s), 0.5); prop("exterior_aircon_unit", Vector3(-11.75, 2.9, 24.9 * s), PI / 2, "exterior_aircon_unit_rusted", 1.0, false)
		# Werkstatt rechts
		box("floor", Vector3(16, 0.02, 22.25 * s), Vector3(7.8, 0.06, 11.3), 0, false, 0.01)
		_wz("wall4", 12.0, 16.5, 28, s, 4.0, [[4.6, 7.0, 0, 2.7], [1.0, 2.8, 1.05, 2.4], [8.6, 10.4, 1.05, 2.4]]); _wz("wall4", 20.0, 16.5, 28, s, 4.0, [[1.2, 4.6, 0, 3.0], [7.0, 10.2, 0, 3.0]])
		wall("wall4", Vector3(12, 0, 16.5 * s), Vector3(20, 0, 16.5 * s), 4.0, 0.4, [[1.4, 3.2, 0, 2.5]]); wall("wall4", Vector3(12, 0, 28 * s), Vector3(20, 0, 28 * s), 4.0, 0.4, [[4.4, 6.4, 0, 2.5], [1.2, 3.0, 1.05, 2.4]])
		roof(12, 20, minf(16.5 * s, 28 * s), maxf(16.5 * s, 28 * s), 4.2, "wall4"); vigas_z(minf(16.5 * s, 28 * s), maxf(16.5 * s, 28 * s), 12, 3.6, -1.0); vigas(12, 20, 28 * s, 3.6, s)
		prop("metal_tool_chest", Vector3(13.0, 0.05, 26.6 * s), 0.1, "", 1.2); prop("portable_generator", Vector3(16.2, 0.05, 20.6 * s), 0.7); prop("old_tyre", Vector3(18.6, 0.13, 23.2 * s), 0.3, "", 1.1, false).rotation.x = PI / 2; prop("old_tyre", Vector3(18.6, 0.32, 23.25 * s), 0.9, "", 1.1, false).rotation.x = PI / 2; prop("Barrel_02", Vector3(12.9, 0.05, 18.0 * s), 0.5); prop("utility_box_02", Vector3(19.3, 0.05, 22.4 * s), -PI / 2)
		lantern(Vector3(16, 2.9, 24.0 * s), 3.0, 0.9); sign_(Vector3(20.24, 3.5, 22.3 * s), PI / 2, Vector2(3.0, 0.62), "WERKSTATT", Color(0.40, 0.09, 0.05), Color(0.95, 0.9, 0.8), 120); awning(Vector3(20.2, 3.6, 25.0 * s), PI / 2, 3.6, 1.5, ["cl_g", "cl_w"])

# ---------------------------------------------------------------- Gasse links
func _alley() -> void:
	for s in [-1.0, 1.0]:
		wall("wall1", Vector3(-34, 0, 11.5 * s), Vector3(-24, 0, 11.5 * s), 4.8, 0.6, [[3.2, 7.0, 0, 3.4]]); arch("wall1", Vector3(-28.9, 0, 11.5 * s), 0, 3.8, 3.4, 0.62, 1.7); _deco("stone", Vector3(-29, 4.9, 11.5 * s), Vector3(10, 0.25, 0.8), 0, 0.04)
		lantern(Vector3(-28.9, 2.9, 11.5 * s), 2.6, 0.4)
		box("stone", Vector3(-31.6, 0.55, 5.0 * s), Vector3(3.4, 1.1, 0.5), 0.0, true, 0.05); box("wall1", Vector3(-26.0, 0.6, 16.8 * s), Vector3(2.0, 1.2, 0.5), 0.0, true, 0.05)
		for q in [[-33.0, 8.8, 1.2], [-32.3, 9.3, 0.8], [-24.9, 7.8, 1.0], [-33.2, 15.0, 1.1], [-25.0, 26.2, 0.9]]: pot(Vector3(q[0], 0, q[1] * s), q[2])
		prop("wooden_military_crate", Vector3(-26.0, 0, 3.4 * s), 0.2, "", 1.35); prop("wooden_crate_02", Vector3(-32.4, 0, 21.0 * s), 0.5, "", 1.5); prop("barrel_03", Vector3(-31.2, 0, 21.4 * s), 0.8); prop("wooden_ladder_02", Vector3(-24.6, 0, 22.6 * s), PI / 2, "", 1.2, false); prop("trashbag", Vector3(-33.2, 0, 24.6 * s), 1.0, "", 1.2, false); prop("trashbag", Vector3(-32.8, 0, 25.1 * s), 2.0, "", 1.0, false)
		barrel(Vector3(-25.2, 0, 13.0 * s)); palm(Vector3(-32.4, 0, 2.2 * s), 5.6, 0.8)
		# Wäscheleinen und Stoffbahnen
		for k in [[5.6, 7.2, 0.0], [5.2, 19.0, 0.3], [4.9, 24.0, -0.3]]:
			var a := Vector3(-34, k[0], k[1] * s); var b := Vector3(-24, k[0] - 1.0, (k[1] + k[2]) * s); cable(a, b, 0.3, 0.008)
			for i in 5: var t := 0.14 + i * 0.17; var p := a.lerp(b, t) - Vector3.UP * 0.3 * 4 * t * (1 - t); var ms: String = ["cl_w", "cl_b", "cl_r", "cl_o", "cl_w"][i]; cloth([ms], p + Vector3(-0.45, 0, 0), p + Vector3(0.45, -0.08, 0), p + Vector3(0.42, -1.0 - 0.2 * (i % 2), 0.06), p + Vector3(-0.42, -0.95, 0.05), 0.02, 4, 4)
		cloth(["cl_o"], Vector3(-34, 4.9, 1.0 * s), Vector3(-24.1, 4.4, 0.4 * s), Vector3(-24.1, 4.5, 4.6 * s), Vector3(-34, 5.0, 5.4 * s), 0.5, 8, 6)

# ---------------------------------------------------------------- Hauptstraße rechts
func _street() -> void:
	for s in [-1.0, 1.0]:
		prop("covered_car", Vector3(30.8, 0, 7.5 * s), 0.05 if s > 0 else PI); prop("covered_car", Vector3(23.4, 0, 19.0 * s), 0.1); prop("covered_car", Vector3(31.2, 0, 27.5 * s), PI + 0.15)
		container(Vector3(28.8, 0, 14.2 * s), 0.25 * s, "open", 2 if s > 0 else 1); box("pave", Vector3(24.0, 0.5, 9.6 * s), Vector3(2.4, 1.0, 0.7), 0.2 * s, true, 0.05)
		for q in [[24.6, 4.2, 1.45], [28.6, 21.4, 0.2], [26.4, 21.8, -0.1], [22.6, 30.4, 0.3], [31.6, 34.6, 0.1], [29.4, 35.0, -0.15]]: prop("concrete_road_barrier" if rng.randf() < 0.5 else "concrete_road_barrier_02", Vector3(q[0], 0, q[1] * s), q[2] * s, "", 1.15)
		for q in [[32.8, 3.6], [33.0, 18.6], [21.4, 12.8]]: barrel(Vector3(q[0], 0, q[1] * s))
		for q in [[21.4, 14.2, 1.0], [33.0, 11.5, 0.9], [21.3, 29.6, 1.2]]: pot(Vector3(q[0], 0, q[1] * s), q[2])
		palm(Vector3(33.0, 0, 24.0 * s), 7.0, -0.8); palm(Vector3(21.3, 0, 32.4 * s), 6.2, 0.7); prop("metal_trash_can", Vector3(33.0, 0, 15.4 * s), 0.6); prop("wooden_military_crate", Vector3(27.2, 0, 27.6 * s), 0.6, "", 1.35)
		# Strommasten mit Leitungen
		for z in [10.0, 30.0]: _pole(Vector3(21.0, 0, z * s) if z < 20 else Vector3(21.0, 0, z * s))
		for d in [-0.7, 0.0, 0.7]: cable(Vector3(21.0 + d, 6.9, 30.0 * s), Vector3(21.0 + d, 6.9, 10.0 * s), 0.7); cable(Vector3(21.0 + d, 6.9, 30.0 * s), Vector3(20.0 + d, 7.5, 52.0 * s), 0.6)
		cable(Vector3(21.0, 6.9, 10.0 * s), Vector3(34.0, 5.6, 6.0 * s), 0.5); cable(Vector3(21.0, 6.9, 30.0 * s), Vector3(12.0, 4.2, 27.0 * s), 0.4)
	for d in [-0.7, 0.0, 0.7]: cable(Vector3(21.0 + d, 6.9, -10.0), Vector3(21.0 + d, 6.9, 10.0), 0.7)
	_stall(Vector3(31.5, 0, 0), -PI / 2, ["cl_o", "cl_r"], 1)
func _pole(p: Vector3) -> void:
	tube("wood", p, p + Vector3.UP * 7.4, 0.13, 0.09, true, 14); collider(Transform3D(Basis(), p + Vector3.UP * 2), Vector3(0.24, 4, 0.24)); _deco("wood", p + Vector3.UP * 6.75, Vector3(1.8, 0.11, 0.11)); for d in [-0.7, 0.0, 0.7]: lathe("white", p + Vector3(d, 6.8, 0), [[0.03, 0.0], [0.05, 0.03], [0.03, 0.06], [0.05, 0.09], [0.0, 0.13]], 10)

func _start_areas() -> void:
	for s in [-1.0, 1.0]:
		for q in [[-10.0, 32.0, 4.0, 0.0], [10.5, 33.0, 4.4, 0.1], [0.0, 35.6, 3.4, 0.0], [-27.6, 33.6, 3.0, 0.3]]: box("wall1", Vector3(q[0], 0.6, q[1] * s), Vector3(q[2], 1.2, 0.5), q[3], true, 0.06); _deco("stone", Vector3(q[0], 1.24, q[1] * s), Vector3(q[2] + 0.16, 0.1, 0.62), q[3], 0.03)
		prop("covered_car", Vector3(-19.4, 0, 32.6 * s), 1.4); container(Vector3(-30.6, 0, 38.0 * s), 0.1, "closed", 4 if s > 0 else 0); container(Vector3(13.6, 0, 40.4 * s), PI / 2 + 0.08, "half", 3 if s > 0 else 5)
		for q in [[-5.4, 29.6], [6.4, 29.8], [-15.0, 36.0], [18.4, 34.0]]: prop("wooden_military_crate", Vector3(q[0], 0, q[1] * s), rng.randf_range(-0.5, 0.5), "", 1.35)
		for q in [[-9.0, 27.6], [9.4, 22.8], [-24.8, 30.0], [7.6, 38.8]]: barrel(Vector3(q[0], 0, q[1] * s))
		for q in [[-8.4, 17.4, 6.6], [9.0, 27.0, 6.0], [-22.6, 40.0, 7.2], [4.6, 41.0, 6.4], [27.0, 41.5, 7.0]]: palm(Vector3(q[0], 0, q[1] * s), q[2], rng.randf_range(0.5, 1.1))
		for i in 14: var q := Vector3(rng.randf_range(-33, 33), 0, rng.randf_range(28, 45) * s); prop("weed_plant_02", q, rng.randf() * 6, "weed_plant_02_%s_LOD0" % ["a", "b", "c"][rng.randi() % 3], rng.randf_range(1.2, 2.2), false)
		prop("painted_wooden_bench", Vector3(-3.0, 0, 26.0 * s), 0.0 if s > 0 else PI, "", 1.0, false)

# ---------------------------------------------------------------- Stadt jenseits der Mauern
func _far() -> void:
	var g := RandomNumberGenerator.new(); g.seed = 4
	for i in 46:
		var a := TAU * i / 46.0 + g.randf_range(-0.05, 0.05); var r := g.randf_range(0.0, 1.0); var c := Vector3(cos(a) * (52 + r * 24), 0, sin(a) * (60 + r * 22)); var h := g.randf_range(4.5, 9.5) + r * 3.0; var w := Vector3(g.randf_range(7, 12), h, g.randf_range(7, 12)); var m: String = WM[g.randi() % 6]
		_deco(m, c + Vector3.UP * h / 2, w, 0, 0.05); _deco(m, c + Vector3.UP * (h + 0.2), Vector3(w.x + 0.3, 0.5, w.z + 0.3), 0, 0.05)
		for k in 3:
			for f in [[Vector3(-(w.x / 2 + 0.02) * signf(c.x), 0, -w.z / 3 + k * w.z / 3), Vector3(0.04, 1.3, 0.9)], [Vector3(-w.x / 3 + k * w.x / 3, 0, -(w.z / 2 + 0.02) * signf(c.z)), Vector3(0.9, 1.3, 0.04)]]:
				for y in [h - 1.8, h - 4.8]: if y > 1: _deco("pane", c + f[0] + Vector3.UP * y, f[1], 0, 0.002)
		if g.randf() < 0.22: lathe("wall2", c + Vector3.UP * h, [[w.x * 0.32, 0.0], [w.x * 0.32, 0.8], [w.x * 0.27, 1.8], [w.x * 0.15, 2.8], [0.0, 3.2]], 24)
		elif g.randf() < 0.5: tank(c + Vector3(1, h + 0.4, 1))
	for q in [Vector3(-58, 0, -52), Vector3(50, 0, 66)]:
		lathe("wall2", q, [[2.4, 0.0], [2.4, 6.0], [1.9, 6.4], [1.7, 17.0], [2.5, 17.8], [2.5, 18.8], [2.3, 18.8], [1.3, 18.9], [1.2, 23.0], [1.6, 23.4], [1.3, 24.4], [0.5, 25.8], [0.0, 26.6]], 24); lathe("brass", q + Vector3.UP * 26.5, [[0.08, 0.0], [0.22, 0.3], [0.06, 0.6], [0.14, 0.9], [0.0, 1.6]], 10)
	for i in 14: var a := TAU * i / 14.0 + 0.2; palm(Vector3(cos(a) * 46, 0, sin(a) * 56), g.randf_range(8.5, 12), 1.4)

func _lights() -> void:
	for s in [-1.0, 1.0]:
		for q in [Vector3(-9.6, 3.4, 2.4 * s), Vector3(20.35, 3.2, 2.4 * s), Vector3(6.75, 3.2, 21.0 * s), Vector3(-6.75, 3.2, 21.0 * s), Vector3(-24.35, 3.0, 6.0 * s)]: lantern(q + Vector3(0.15 * signf(q.x) * (1 if absf(q.x) < 21 and q.x > 0 or q.x > -10 else -1), 0, 0), 2.8, 0.25)
	_probes([[Vector3(-17, 1.75, 0), Vector3(14, 3.3, 18), true], [Vector3(-17, 5.1, 0), Vector3(14, 3.3, 18), true], [Vector3(15, 2.1, 0), Vector3(10, 4.2, 16), true], [Vector3(0, 5, 0), Vector3(20, 12, 40), false], [Vector3(27, 5, 0), Vector3(14, 12, 90), false]])

func _points() -> void:
	for i in 10:
		var x := -14.0 + i * 3.1; spawns[0].append(Vector3(x, 0.1, 43.2)); spawns[1].append(Vector3(x, 0.1, -43.2))
	flags = [Vector3(0, 0.05, 30.5), Vector3(0, 0.05, 0), Vector3(0, 0.05, -30.5)]
	zones = [Vector3(0, 0.05, 0), Vector3(-29, 0.05, 0), Vector3(0, 0.05, 31), Vector3(15, 0.05, 0), Vector3(0, 0.05, -31)]

var dust: GPUParticles3D
func _weather(night: bool) -> void:
	if dust == null:
		dust = GPUParticles3D.new(); dust.amount = 420; dust.lifetime = 9.0; dust.preprocess = 9.0; dust.local_coords = false; dust.visibility_aabb = AABB(Vector3(-22, -8, -22), Vector3(44, 16, 44)); dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m := ParticleProcessMaterial.new(); m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; m.emission_box_extents = Vector3(18, 4, 18); m.direction = Vector3(1, 0.1, 0.3); m.spread = 25; m.initial_velocity_min = 0.3; m.initial_velocity_max = 1.1; m.gravity = Vector3.ZERO; m.turbulence_enabled = true; m.turbulence_noise_strength = 0.6
		var c := Curve.new(); c.add_point(Vector2(0, 0)); c.add_point(Vector2(0.2, 1)); c.add_point(Vector2(0.8, 1)); c.add_point(Vector2(1, 0)); var ct := CurveTexture.new(); ct.curve = c; m.scale_curve = ct; dust.process_material = m
		var q := QuadMesh.new(); q.size = Vector2(0.014, 0.014); var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mt.albedo_color = Color(1.0, 0.92, 0.75, 0.42); mt.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; q.material = mt; dust.draw_pass_1 = q; add_child(dust)
	dust.visible = not night; dust.emitting = not night
func _process(_dt: float) -> void:
	if dust and dust.visible:
		var c := get_viewport().get_camera_3d()
		if c: dust.global_position = c.global_position
