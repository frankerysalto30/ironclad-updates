class_name FX
extends Node3D
## Effekte mit Pools: Einschläge, Einschusslöcher, Leuchtspuren, Hülsen, Explosionen, Rauch, Blut.

var pools := {}
var idx := {}
var tracers := []
var decals: Array[Decal] = []
var di := 0
var shells := []
var si := 0
var hole_tex := {}
var smokes := []      # [Position, Ende]

func _ready() -> void:
	_pool("dust", 14, _parts(14, 0.9, _puff(Color(0.55, 0.52, 0.47, 0.55)), 0.25, 1.1, 1.6, 40, Vector3(0, -0.6, 0), 3.0))
	_pool("chips", 14, _parts(16, 0.8, _solid(Color(0.40, 0.385, 0.36)), 0.004, 0.018, 5.0, 45, Vector3(0, -11, 0), 0.0, true))
	_pool("sparks", 14, _parts(26, 0.5, _spark(0.0045, 0.17), 1.0, 1.0, 9.0, 48, Vector3(0, -12, 0), 1.0, false, true))
	_pool("wood", 6, _parts(16, 0.8, _solid(Color(0.42, 0.27, 0.14)), 0.005, 0.022, 4.0, 45, Vector3(0, -11, 0), 0.0, true))
	_pool("blood", 12, _parts(14, 0.55, _puff(Color(0.22, 0.008, 0.006, 0.85)), 0.08, 0.42, 2.0, 50, Vector3(0, -5, 0), 1.5))
	_pool("fire", 4, _parts(26, 1.5, _puff(Color(0.16, 0.14, 0.13, 0.95), 1.0), 1.0, 3.6, 5.5, 180, Vector3(0, 1.6, 0), 4.5))
	_pool("bsmoke", 4, _parts(22, 4.5, _puff(Color(0.20, 0.19, 0.18, 0.6)), 1.6, 5.0, 2.4, 180, Vector3(0, 0.7, 0), 1.6))
	_pool("bspark", 4, _parts(110, 1.3, _spark(0.012, 0.5), 1.0, 1.0, 19.0, 90, Vector3(0, -13, 0), 0.5, false, true))
	_pool("debris", 4, _parts(44, 1.9, _solid(Color(0.15, 0.135, 0.12)), 0.015, 0.07, 11.0, 75, Vector3(0, -13, 0), 0.0, true))
	_pool("ring", 4, _parts(34, 1.1, _puff(Color(0.5, 0.47, 0.43, 0.4)), 0.7, 2.6, 9.0, 88, Vector3.ZERO, 7.0))
	_pool("ping", 10, _parts(1, 0.07, _ping(4.0), 0.30, 0.34, 0.0, 0, Vector3.ZERO, 0.0))
	_pool("bping", 3, _parts(1, 0.16, _ping(9.0), 7.0, 8.0, 0.0, 0, Vector3.ZERO, 0.0))
	_pool("jet", 14, _parts(7, 0.55, _puff(Color(0.62, 0.59, 0.54, 0.6)), 0.05, 0.42, 3.8, 11, Vector3(0, -1.2, 0), 4.5))
	_pool("heal", 6, _parts(8, 0.8, _solid_glow(Color(0.3, 1.0, 0.45)), 0.012, 0.03, 1.4, 70, Vector3(0, 1.2, 0), 1.0, true))
	_pool("mz", 16, _parts(4, 0.8, _puff(Color(0.62, 0.62, 0.64, 0.13)), 0.06, 0.42, 1.8, 14, Vector3(0, 0.5, 0), 3.0))
	for k in ["concrete", "metal", "wood", "blood", "scorch"]: hole_tex[k] = _hole(k)
	for i in 110:
		var d := Decal.new(); d.visible = false; d.cull_mask = 1; d.distance_fade_enabled = true; d.distance_fade_begin = 30; d.distance_fade_length = 8; add_child(d); decals.append(d)
	var tm := QuadMesh.new(); tm.size = Vector2(2, 1); tm.orientation = PlaneMesh.FACE_Y
	var tmat := ShaderMaterial.new(); tmat.shader = preload("res://shaders/tracer.gdshader")
	for i in 40:
		var m := MeshInstance3D.new(); m.mesh = tm; m.material_override = tmat; m.visible = false; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.extra_cull_margin = 5; m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(m); tracers.append({m = m, on = false})
	var sm := CylinderMesh.new(); sm.top_radius = 0.0045; sm.bottom_radius = 0.0052; sm.height = 0.04; sm.radial_segments = 8
	var brass := StandardMaterial3D.new(); brass.albedo_color = Color(0.8, 0.52, 0.2); brass.metallic = 1; brass.roughness = 0.25
	var sm2 := CylinderMesh.new(); sm2.top_radius = 0.0095; sm2.bottom_radius = 0.0095; sm2.height = 0.062; sm2.radial_segments = 10
	var red := StandardMaterial3D.new(); red.albedo_color = Color(0.45, 0.03, 0.02); red.roughness = 0.5
	for i in 40:
		var m := MeshInstance3D.new(); m.mesh = sm; m.material_override = brass; m.visible = false; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(m); shells.append({m = m, v = Vector3.ZERO, r = Vector3.ZERO, t = 0.0, hit = false, y = 0.0, a = [sm, brass, sm2, red]})

func _puff(c: Color, fire := 0.0) -> Material:
	var m := ShaderMaterial.new(); m.shader = preload("res://shaders/puff.gdshader")
	m.set_shader_parameter("noise_tex", Lib.noise()); m.set_shader_parameter("color", c); m.set_shader_parameter("fire", fire)
	return m
func _solid(c: Color) -> Material:
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = 0.9; return m
func _solid_glow(c: Color) -> Material: return _glow(c, 1.4)
func _spark(w: float, l: float) -> Material:
	var m := ShaderMaterial.new(); m.shader = preload("res://shaders/spark.gdshader"); m.set_shader_parameter("width", w); m.set_shader_parameter("len", l); return m
func _ping(p: float) -> Material:
	var m := ShaderMaterial.new(); m.shader = preload("res://shaders/ping.gdshader"); m.set_shader_parameter("power", p); return m

func _parts(n: int, life: float, mat: Material, s0: float, s1: float, speed: float, spread: float, grav: Vector3, damp: float, cube := false, streak := false) -> Callable:
	return func() -> GPUParticles3D:
		var p := GPUParticles3D.new(); p.amount = n; p.lifetime = life; p.one_shot = true; p.explosiveness = 0.96; p.emitting = false; p.local_coords = false
		p.visibility_aabb = AABB(Vector3(-8, -4, -8), Vector3(16, 14, 16)); p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var pm := ParticleProcessMaterial.new()
		pm.direction = Vector3(0, 0, -1); pm.spread = spread; pm.initial_velocity_min = speed * 0.25; pm.initial_velocity_max = speed; pm.gravity = grav; pm.damping_min = damp * 0.7; pm.damping_max = damp
		pm.lifetime_randomness = 0.45
		if cube or streak: pm.scale_min = s0; pm.scale_max = s1
		else:
			pm.scale_min = s1 * 0.7; pm.scale_max = s1
			var cv := Curve.new(); cv.add_point(Vector2(0, s0 / s1)); cv.add_point(Vector2(0.25, 0.65)); cv.add_point(Vector2(1, 1)); var ct := CurveTexture.new(); ct.curve = cv; pm.scale_curve = ct
		if cube: pm.angular_velocity_min = -600; pm.angular_velocity_max = 600; pm.particle_flag_rotate_y = true
		p.process_material = pm
		var mesh: Mesh
		if streak:
			mesh = QuadMesh.new(); p.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Y_TO_VELOCITY
		elif cube:
			var b := SphereMesh.new(); b.radial_segments = 5; b.rings = 2; b.radius = 0.5; b.height = 0.75; mesh = b   # unregelmäßiger Splitter
		else: mesh = QuadMesh.new()
		(mesh as PrimitiveMesh).material = mat
		p.draw_pass_1 = mesh
		return p

func _pool(k: String, n: int, mk: Callable) -> void:
	pools[k] = []; idx[k] = 0
	for i in n:
		var p: GPUParticles3D = mk.call(); add_child(p); pools[k].append(p)

func emit(k: String, pos: Vector3, dir: Vector3, sc := 1.0) -> void:
	var a: Array = pools[k]; var p: GPUParticles3D = a[idx[k]]; idx[k] = (idx[k] + 1) % a.size()
	p.global_transform = Transform3D(_look(dir).scaled(Vector3.ONE * sc), pos)
	p.restart(); p.emitting = true

static func _look(d: Vector3) -> Basis:
	d = d.normalized()
	return Basis.looking_at(d, Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT)

func _hole(k: String) -> Array:
	var N := 128; var im := Image.create(N, N, true, Image.FORMAT_RGBA8); var nm := Image.create(N, N, true, Image.FORMAT_RGBA8)
	var fn := FastNoiseLite.new(); fn.seed = k.hash(); fn.frequency = 0.05; fn.fractal_octaves = 4
	var hf := func(x: float, y: float) -> float:
		var p := Vector2(x - N / 2.0, y - N / 2.0) / (N / 2.0); var r := p.length() + fn.get_noise_2d(x, y) * 0.22
		return smoothstep(0.10, 0.42, r)
	for y in N:
		for x in N:
			var p := Vector2(x - N / 2.0, y - N / 2.0) / (N / 2.0); var n := fn.get_noise_2d(x, y); var r := p.length() + n * 0.35
			var c := Color(0, 0, 0, 0)
			match k:
				"concrete":
					var core := 1.0 - smoothstep(0.10, 0.17, p.length() + n * 0.05); var crater := 1.0 - smoothstep(0.38, 0.55, r)
					c = Color(0.62, 0.60, 0.56).lerp(Color(0.03, 0.03, 0.03), core); c = c.darkened(0.25 * (1.0 - smoothstep(0.1, 0.35, r))); c.a = maxf(crater * 0.95, (1.0 - smoothstep(0.4, 1.0, p.length())) * 0.18)
				"metal":
					var core := 1.0 - smoothstep(0.15, 0.20, p.length() + n * 0.03); var rim := 1.0 - smoothstep(0.24, 0.42, r)
					c = Color(0.62, 0.62, 0.62).lerp(Color(0.01, 0.01, 0.01), core); c.a = maxf(core, rim * 0.95)
				"wood":
					var q := Vector2(p.x * 2.2, p.y * 0.8); var core := 1.0 - smoothstep(0.14, 0.2, p.length()); var sp := 1.0 - smoothstep(0.35, 0.5, q.length() + n * 0.5)
					c = Color(0.62, 0.44, 0.26).lerp(Color(0.03, 0.02, 0.01), core); c.a = maxf(core, sp * 0.9)
				"blood":
					var s := 1.0 - smoothstep(0.35, 0.5, r + n * 0.6); c = Color(0.16, 0.004, 0.003); c.a = s * 0.92
				"scorch":
					var s := 1.0 - smoothstep(0.05, 1.0, r); c = Color(0.015, 0.013, 0.012); c.a = pow(clampf(s, 0, 1), 1.1) * 0.95
			im.set_pixel(x, y, c)
			var h0: float = hf.call(x, y); var dx: float = hf.call(x + 1.0, y) - h0; var dy: float = hf.call(x, y + 1.0) - h0
			var v := Vector3(-dx * 7.0, dy * 7.0, 1).normalized()
			nm.set_pixel(x, y, Color(v.x * 0.5 + 0.5, v.y * 0.5 + 0.5, v.z * 0.5 + 0.5, 1))
	im.generate_mipmaps(); nm.generate_mipmaps()
	return [ImageTexture.create_from_image(im), ImageTexture.create_from_image(nm)]

func decal(k: String, pos: Vector3, n: Vector3, size: float) -> void:
	var d := decals[di]; di = (di + 1) % decals.size()
	d.texture_albedo = hole_tex[k][0]; d.texture_normal = hole_tex[k][1] if k in ["concrete", "metal", "wood"] else null
	d.size = Vector3(size, 0.3 if k != "scorch" else 1.5, size); d.normal_fade = 0.4
	var b := _look(n); b = Basis(n.normalized(), randf() * TAU) * Basis(b.x, -b.z, b.y)
	d.global_transform = Transform3D(b.orthonormalized(), pos); d.visible = true

func impact(kind: String, pos: Vector3, n: Vector3) -> void:
	match kind:
		"metal":
			emit("sparks", pos, n); emit("ping", pos + n * 0.03, n, randf_range(0.7, 1.2)); emit("dust", pos, n, 0.35); decal("metal", pos, n, 0.075); Lib.play3d(self, "imp_metal_%d" % (randi() % 5), pos, -4, 34)
		"wood":
			emit("wood", pos, n); emit("dust", pos, n, 0.4); decal("wood", pos, n, 0.09); Lib.play3d(self, "imp_conc_%d" % (randi() % 4), pos, -3, 28, 0.75)
		"flesh":
			emit("blood", pos, n); Lib.play3d(self, "imp_flesh_%d" % (randi() % 4), pos, 0, 26)
		_:
			emit("dust", pos, n, 0.7); emit("jet", pos, n, randf_range(0.7, 1.2)); emit("chips", pos, n); decal("concrete", pos, n, 0.13); Lib.play3d(self, "imp_conc_%d" % (randi() % 4), pos, -3, 32)

func tracer(a: Vector3, b: Vector3, speed := 260.0, col := Color(0, 0, 0, 0)) -> void:
	if a.distance_to(b) < 0.3: return
	for t in tracers:
		if not t.on:
			t.on = true; t.a = a; t.b = b; t.p = 0.0; t.L = a.distance_to(b); t.s = speed; t.m.visible = false; t.f = 0; t.m.set_instance_shader_parameter("tint", col)
			return

func shell(pos: Vector3, vel: Vector3, big := false) -> void:
	var s: Dictionary = shells[si]; si = (si + 1) % shells.size()
	s.m.mesh = s.a[2] if big else s.a[0]; s.m.material_override = s.a[3] if big else s.a[1]
	s.m.global_position = pos; s.m.rotation = Vector3(randf() * 6, randf() * 6, 0); s.v = vel; s.r = Vector3(randf_range(-20, 20), randf_range(-9, 9), randf_range(-20, 20)); s.t = 5.0; s.hit = false; s.m.visible = true
	var q := PhysicsRayQueryParameters3D.create(pos, pos + Vector3.DOWN * 12, 1); var r := get_world_3d().direct_space_state.intersect_ray(q)
	s.y = r.position.y + 0.006 if r else pos.y - 3.0

## Abschusseffekte aus der Soldatenakte, werden erst bei Bedarf angelegt
const FLO := {"kfunk": 1, "konf": 4, "kasche": 1, "kblitz": 1, "kgold": 1, "kseele": 1}
func _glow(col: Color, e: float) -> Material:
	var m := StandardMaterial3D.new(); m.albedo_color = col; m.metallic = 0.6; m.roughness = 0.3; m.emission_enabled = true; m.emission = col; m.emission_energy_multiplier = e; return m
func _blue(m: ShaderMaterial) -> Material: m.set_shader_parameter("tint", Color(0.35, 0.65, 1.0, 1.0)); return m
func flourish(k: String, pos: Vector3) -> void:
	if not pools.has(k + "0"):
		var up := Vector3(0, -5.5, 0)
		match k:
			"kfunk": _pool("kfunk0", 3, _parts(90, 1.2, _spark(0.008, 0.34), 1.0, 1.0, 8.5, 75, Vector3(0, -9, 0), 0.8, false, true))
			"konf":
				var C := [Color(1.0, 0.2, 0.25), Color(0.2, 0.6, 1.0), Color(1.0, 0.8, 0.1), Color(0.25, 0.9, 0.4)]
				for i in 4: _pool("konf%d" % i, 3, _parts(26, 2.6, _glow(C[i], 0.35), 0.02, 0.05, 6.0, 65, Vector3(0, -3.2, 0), 2.6, true))
			"kasche": _pool("kasche0", 3, _parts(26, 2.6, _puff(Color(0.05, 0.045, 0.045, 0.8)), 0.25, 1.1, 1.8, 180, Vector3(0, 0.9, 0), 1.8))
			"kblitz": _pool("kblitz0", 3, _parts(70, 0.45, _blue(_spark(0.012, 0.6)), 1.0, 1.0, 15.0, 180, Vector3.ZERO, 3.0, false, true))
			"kgold": _pool("kgold0", 3, _parts(80, 2.2, _glow(Color(1.0, 0.68, 0.15), 0.8), 0.015, 0.045, 6.5, 60, Vector3(0, -7, 0), 0.6, true))
			"kseele": _pool("kseele0", 3, _parts(16, 2.4, _puff(Color(0.35, 0.75, 1.0, 0.5)), 0.2, 0.7, 1.4, 22, Vector3(0, 1.6, 0), 0.8))
	for i in FLO[k]: emit(k + str(i), pos, Vector3.UP)
	if k == "kblitz": emit("ping", pos, Vector3.UP, 5.0)
	if k == "kseele": emit("ping", pos, Vector3.UP, 3.0)

func explosion(pos: Vector3, big := 1.0) -> void:
	emit("fire", pos + Vector3.UP * 0.5, Vector3.UP, big); emit("bsmoke", pos + Vector3.UP * 0.8, Vector3.UP, big); emit("bspark", pos + Vector3.UP * 0.2, Vector3.UP, big); emit("debris", pos + Vector3.UP * 0.2, Vector3.UP, big); emit("ring", pos + Vector3.UP * 0.25, Vector3.UP, big)
	emit("bping", pos + Vector3.UP * 0.6, Vector3.UP, big); decal("scorch", pos, Vector3.UP, 5.0 * big)
	var l := OmniLight3D.new(); l.light_color = Color(1, 0.55, 0.22); l.omni_range = 22 * big; l.light_energy = 26; l.shadow_enabled = false; add_child(l); l.global_position = pos + Vector3.UP * 1.4
	var tw := l.create_tween(); tw.tween_property(l, "light_energy", 0.0, 0.5).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT); tw.tween_callback(l.queue_free)
	Lib.play3d(self, "explosion_%d" % (randi() % 2), pos, 9, 170); Lib.play3d(self, "explosion_far", pos, 2, 300)

func smoke(pos: Vector3, dur := 13.0) -> void:
	var mk: Callable = _parts(60, 6.0, _puff(Color(0.72, 0.73, 0.75, 0.85)), 1.4, 5.2, 2.6, 180, Vector3(0, 0.12, 0), 1.5)
	var p: GPUParticles3D = mk.call(); p.one_shot = false; p.explosiveness = 0.0; p.preprocess = 0.0; add_child(p); p.global_position = pos + Vector3.UP * 0.6; p.emitting = true
	smokes.append([pos + Vector3.UP * 1.3, int(Soldier.clock * 1000.0) + int(dur * 1000) + 1500])
	Lib.play3d(self, "slide", pos, 0, 30, 0.6)
	get_tree().create_timer(dur).timeout.connect(_off.bind(p.get_instance_id(), false))
	get_tree().create_timer(dur + 7).timeout.connect(_off.bind(p.get_instance_id(), true))

func smoke_blocks(a: Vector3, b: Vector3) -> bool:
	var now := int(Soldier.clock * 1000.0)
	for s in smokes:
		if now < s[1] and Geometry3D.get_closest_point_to_segment(s[0], a, b).distance_to(s[0]) < 2.9: return true
	return false

func _process(dt: float) -> void:
	for t in tracers:
		if not t.on: continue
		t.p += t.s * dt * (0.5 if t.f == 0 else 1.0); t.f += 1
		var d: Vector3 = (t.b - t.a) / maxf(t.L, 0.01); var ln: float = minf(5.0, t.p); var hd: float = minf(t.p, t.L)
		if t.p - ln > t.L: t.on = false; t.m.visible = false; continue
		var tail: float = maxf(t.p - ln, 0.0); var mid: float = (hd + tail) * 0.5
		var b := _look(-d); t.m.global_transform = Transform3D(Basis(b.x, b.y, d * maxf(hd - tail, 0.05)), t.a + d * mid); t.m.visible = true
	for s in shells:
		if s.t <= 0.0: continue
		s.t -= dt
		if s.t <= 0.0: s.m.visible = false; continue
		if s.v == Vector3.ZERO: continue
		s.v.y -= 11.0 * dt; s.m.global_position += s.v * dt; s.m.rotation += s.r * dt
		if s.m.global_position.y < s.y:
			s.m.global_position.y = s.y
			if not s.hit: s.hit = true; Lib.play3d(self, "shell_%d" % (randi() % 4), s.m.global_position, -10, 9)
			if absf(s.v.y) < 0.8: s.v = Vector3.ZERO; s.m.rotation = Vector3(PI / 2, s.m.rotation.y, 0)
			else: s.v = Vector3(s.v.x * 0.5, -s.v.y * 0.32, s.v.z * 0.5); s.r *= 0.6

func _off(id: int, kill: bool) -> void:
	if not is_instance_id_valid(id): return
	if kill: (instance_from_id(id) as Node).queue_free()
	else: instance_from_id(id).set("emitting", false)
