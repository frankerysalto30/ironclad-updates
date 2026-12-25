class_name ViewModel
extends Node3D
## Ego-Ansicht: Waffe + Arme, komplett prozedural animiert (Rückstoß, Sway, Zielen, Nachladen …).

const S := 1.12
const FOV := 55.0

var w: Dictionary
var id := ""
var pivot: Node3D
var gun: Node3D
var arms: Node3D
var ik: ArmIK
var sk: Skeleton3D
var mag: Node3D
var mag_rest: Vector3
var slide: Node3D
var slide_rest: Vector3
var pump: Node3D
var pump_rest: Vector3
var sight := Vector3.ZERO
var eye := 0.2
var trig := Vector3.ZERO
var muzzle := Vector3.ZERO
var lh := {} # linke Hand: P, n, f, a
var flash_parts: Array[MeshInstance3D] = []
var flash_light: OmniLight3D
var flash_t := 0.0

var ads := 0.0
var stow := 0.0             # Waffe wird vor dem Wechsel gesenkt
var look_s := Vector2.ZERO  # geglättete Mausbewegung
var vel_o := Vector3.ZERO
var iner := Vector3.ZERO    # Trägheit beim Anlaufen, Bremsen und Richtungswechsel
var iner_v := Vector3.ZERO
var tilt := 0.0
var sprint := 0.0
var crouch := 0.0
var slide_a := 0.0
var bob := 0.0
var bob_amt := 0.0
var sway := Vector2.ZERO
var sway_v := Vector2.ZERO
var rk := Vector3.ZERO      # Rückstoß-Position
var rk_v := Vector3.ZERO
var rr := Vector3.ZERO      # Rückstoß-Rotation
var rr_v := Vector3.ZERO
var land := 0.0
var land_v := 0.0
var bolt_t := 1.0
var reload_t := -1.0
var reload_d := 1.0
var reload_empty := false
var equip_t := 0.0
var melee_t := 1.0
var throw_t := 1.0
var inspect_t := 1.0
var time := 0.0
var knife: Node3D
var nade: Node3D

func _ready() -> void:
	pivot = Node3D.new()
	add_child(pivot)
	arms = Lib.scene("chars/arms").instantiate()
	add_child(arms)
	sk = arms.find_children("*", "Skeleton3D", true, false)[0]
	for mi: MeshInstance3D in arms.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = Lib.char_material("sm005_body", true, Color.WHITE, Settings.suit)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 4.0
	ik = ArmIK.new(sk)
	# sanftes Fülllicht nur für Waffe und Arme (Ebene 3)
	for q in [[Vector3(-0.45, 0.45, 0.25), Color(1.0, 0.97, 0.92), 0.72], [Vector3(0.6, 0.15, -0.2), Color(1.0, 0.88, 0.74), 0.38]]:
		var fl := OmniLight3D.new(); fl.position = q[0]; fl.light_color = q[1]; fl.light_energy = q[2]; fl.omni_range = 2.2; fl.light_cull_mask = 4; fl.light_volumetric_fog_energy = 0; fl.light_bake_mode = Light3D.BAKE_DISABLED; add_child(fl)
	flash_light = OmniLight3D.new()
	flash_light.light_color = Color(1, 0.74, 0.46)
	flash_light.omni_range = 9.0
	flash_light.light_energy = 0.0
	flash_light.shadow_enabled = false
	add_child(flash_light)
	knife = _knife()
	knife.visible = false
	add_child(knife)

func dress() -> void:
	for mi: MeshInstance3D in arms.find_children("*", "MeshInstance3D", true, false): mi.material_override = Lib.char_material("sm005_body", true, Color.WHITE, Settings.suit)
func _knife() -> Node3D:
	var k := Node3D.new()
	var blade := MeshInstance3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := [Vector2(0, 0.014), Vector2(0.10, 0.014), Vector2(0.175, -0.004), Vector2(0.12, -0.015), Vector2(0, -0.013)]
	for s in [-1.0, 1.0]:
		for i in pts.size():
			var a: Vector2 = pts[i]; var bb: Vector2 = pts[(i + 1) % pts.size()]
			var tri := [Vector3(s * 0.0022, 0.004, -0.07), Vector3(0, a.y, -a.x), Vector3(0, bb.y, -bb.x)]
			if s > 0: tri.reverse()
			for v in tri:
				st.set_color(Color(0.3, 1, 0)); st.add_vertex(v)
	st.generate_normals()
	blade.mesh = st.commit()
	blade.material_override = Lib.gun_material("Grey_Light", 0, true)
	k.add_child(blade)
	var hnd := MeshInstance3D.new()
	var c := CapsuleMesh.new(); c.radius = 0.014; c.height = 0.12
	hnd.mesh = c; hnd.rotation.x = PI / 2; hnd.position.z = 0.055
	hnd.material_override = Lib.gun_material("Black", 0, true)
	k.add_child(hnd)
	for m: MeshInstance3D in [blade, hnd]:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.extra_cull_margin = 2
	return k

func setup(wid: String, camo := 0, att: Array = Weapons.NONE) -> void:
	id = wid
	w = Weapons.eff(wid, att)
	for c in pivot.get_children(): c.free()
	flash_parts.clear()
	gun = Lib.gun_model(w.file, camo, true)
	gun.scale = Vector3.ONE * S
	pivot.add_child(gun)
	var fit := Lib.attach(gun, w, camo, true)
	var t := Lib.part(gun, "Trigger")
	trig = t.position
	mag = Lib.part(gun, "Magazine")
	mag_rest = mag.position if mag else Vector3.ZERO
	pump = Lib.part(gun, "Pump")
	pump_rest = pump.position if pump else Vector3.ZERO
	slide = Lib.part(gun, "Slide")
	if slide == null: slide = Lib.part(gun, "Bolt")
	slide_rest = slide.position if slide else Vector3.ZERO
	var body := Lib.part(gun, "Body") as MeshInstance3D
	muzzle = fit.muzzle
	# Visierung
	if fit.optic:
		var o: Node3D = fit.optic
		sight = fit.at + Lib.glass_center(o) * o.scale.x
		eye = 0.17 if not w.has("pistol") else 0.30
		if w.optic.begins_with("Magnified"): eye = 0.19
		if w.has("scope"): eye = 0.09
		else:
			var q := MeshInstance3D.new()
			var qm := QuadMesh.new(); qm.size = Vector2(0.05, 0.05)
			if w.optic.begins_with("RedDot"): qm.size = Vector2(0.026, 0.026)
			if w.optic.begins_with("Magnified"): qm.size = Vector2(0.034, 0.034)
			q.mesh = qm
			var rm := ShaderMaterial.new(); rm.shader = preload("res://shaders/reticle.gdshader")
			rm.set_shader_parameter("fov", FOV)
			rm.set_shader_parameter("style", 1 if w.optic.begins_with("Holo") else (2 if w.optic.begins_with("Magn") else 0))
			if w.optic.ends_with("East"): rm.set_shader_parameter("col", Color(0.15, 1.0, 0.25))
			q.material_override = rm
			q.position = Lib.glass_center(o) + Vector3(0, 0, 0.004)
			q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			q.extra_cull_margin = 2
			o.add_child(q)
	else:
		var ref: MeshInstance3D = slide if w.has("pistol") else body
		if w.has("revolver"): ref = Lib.part(gun, "Topstrap")
		var rb := ref.get_aabb()
		sight = Vector3(0, ref.position.y + rb.end.y - 0.0008, ref.position.z + rb.end.z)
		eye = 0.38 if w.has("pistol") else 0.13
	lh = Lib.left_hand(gun, w, fit.base, camo, true)
	# Mündungsfeuer
	for i in 3:
		var fm := MeshInstance3D.new()
		var qm2 := QuadMesh.new()
		var mt := ShaderMaterial.new(); mt.shader = preload("res://shaders/flash.gdshader")
		mt.set_shader_parameter("noise_tex", Lib.noise()); mt.set_shader_parameter("fp", true); mt.set_shader_parameter("fov", FOV)
		if i < 2:
			qm2.size = Vector2(0.30, 0.13); qm2.center_offset = Vector3(0.15, 0, 0)
			fm.basis = Basis(Vector3(1, 0, 0), i * PI / 2) 
			fm.basis = Basis(Vector3.UP, PI / 2) * fm.basis
		else:
			qm2.size = Vector2(0.26, 0.26); mt.set_shader_parameter("front", true)
		fm.mesh = qm2; fm.material_override = mt; fm.visible = false
		fm.position = muzzle + Vector3(0, 0, -0.01)
		fm.extra_cull_margin = 3
		fm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gun.add_child(fm); flash_parts.append(fm)
	bolt_t = 1.0; reload_t = -1.0; equip_t = 0.0; inspect_t = 1.0
	rk = Vector3.ZERO; rr = Vector3.ZERO; stow = 0.0
	for mi: MeshInstance3D in find_children("*", "MeshInstance3D", true, false): mi.layers = 4

func fire(ads_amt: float) -> void:
	var k: float = lerpf(1.0, 0.55, ads_amt)
	var p: float = clampf(w.rec[0], 0.4, 3.6)
	rk_v += Vector3(randf_range(-0.03, 0.03), 0.12, 1.15 + 0.45 * p) * k * (0.62 if w.has("pistol") else 1.0)
	rr_v += Vector3(1.0 + p * 1.6, randf_range(-0.6, 0.6) * (0.5 + w.rec[1]), randf_range(-1.0, 1.0)) * k * (1.7 if w.has("pistol") else 1.0)
	flash_t = 0.045
	for m in flash_parts:
		m.visible = true
		(m.material_override as ShaderMaterial).set_shader_parameter("seed", randf())
		m.scale = Vector3.ONE * randf_range(0.75, 1.2) * (1.35 if p > 2.0 else 1.0) * (0.3 if w.has("supp") else 1.0)
	flash_light.light_energy = 3.2 if not w.has("supp") else 0.4
	flash_light.position = to_vm(muzzle) + Vector3(0, 0, -0.3)
	bolt_t = 0.0
	inspect_t = 1.0

func reload(dur: float, empty: bool) -> void:
	reload_t = 0.0; reload_d = dur; reload_empty = empty; inspect_t = 1.0

func cancel_reload() -> void:
	reload_t = -1.0
	if mag: mag.visible = true; mag.position = mag_rest; mag.rotation = Vector3.ZERO

func to_vm(p: Vector3) -> Vector3:
	return pivot.transform * (gun.transform * p)

## Weltposition der Mündung, korrigiert auf das Sichtfeld der Kamera
func muzzle_world(cam: Camera3D) -> Vector3:
	var p := to_vm(muzzle)
	var k := tan(deg_to_rad(cam.fov) * 0.5) / tan(deg_to_rad(FOV) * 0.5)
	return cam.global_transform * Vector3(p.x * k, p.y * k, p.z)

static func ss(a: float, b: float, x: float) -> float: return smoothstep(a, b, x)
static func hump(a: float, b: float, c: float, d: float, x: float) -> float: return smoothstep(a, b, x) * (1.0 - smoothstep(c, d, x))

func update(dt: float, st: Dictionary) -> void:
	if w.is_empty(): return
	time += dt
	# Federn
	look_s = look_s.lerp(st.look, 1.0 - exp(-dt * 24.0))
	var vel: Vector3 = st.get("vel", Vector3.ZERO); iner_v -= (vel - vel_o).limit_length(4.0) * 0.045; vel_o = vel
	stow = move_toward(stow, st.get("stow", 0.0), dt / 0.13)
	var n := maxi(1, ceili(dt / 0.008)); var h := dt / n
	for i in n:
		rk_v += (-rk * 420.0 - rk_v * 26.0) * h; rk += rk_v * h
		rr_v += (-rr * 260.0 - rr_v * 19.0) * h; rr += rr_v * h
		land_v += (-land * 190.0 - land_v * 17.0) * h; land += land_v * h
		var tgt: Vector2 = look_s * 0.0011
		tgt = tgt.limit_length(0.05)
		sway_v += ((tgt - sway) * 120.0 - sway_v * 17.0) * h; sway += sway_v * h
		iner_v += (-iner * 95.0 - iner_v * 14.0) * h; iner += iner_v * h
	ads = st.ads
	sprint = lerpf(sprint, st.sprint, 1.0 - exp(-dt * (7.5 if st.sprint > sprint else 11.0)))
	crouch = lerpf(crouch, st.crouch, 1.0 - exp(-dt * 9.0))
	slide_a = lerpf(slide_a, st.slide, 1.0 - exp(-dt * 11.0))
	tilt = lerpf(tilt, st.strafe, 1.0 - exp(-dt * 8.0))
	equip_t = minf(equip_t + dt / 0.42, 1.0)
	melee_t = minf(melee_t + dt / 0.55, 1.0)
	throw_t = minf(throw_t + dt / 0.75, 1.0)
	inspect_t = minf(inspect_t + dt / 3.6, 1.0)
	var spd: float = st.speed
	bob += dt * (spd * 1.55 + 0.0) * (1.0 if st.ground else 0.0)
	bob_amt = lerpf(bob_amt, clampf(spd / 5.0, 0, 1.4) if st.ground else 0.0, 1.0 - exp(-dt * 8.0))
	var a := smoothstep(0, 1, ads)
	var sp := smoothstep(0, 1, sprint) * (1 - a)
	# Grundposition
	var pistol: bool = w.has("pistol")
	var hip := Vector3(0.100, -0.116, -0.292) if not pistol else Vector3(0.075, -0.088, -0.36)
	if w.has("scope"): hip += Vector3(0.012, -0.030, -0.03)
	var hip_o := hip - trig * S + Vector3(0, -0.012, 0)
	var hr := Vector3(0.6, 1.6, 0)
	var ads_o := Vector3(0, 0, -eye) - sight * S
	var pos := hip_o.lerp(ads_o, a)
	var rot := (hr * (1 - a))
	# Bogen beim Anlegen
	pos += Vector3(0.012, -0.020, 0.0) * sin(a * PI); rot.z += sin(a * PI) * 5.0
	# Atmen + Laufwippen
	var m := lerpf(1.0, 0.10, a)
	pos += Vector3(sin(time * 0.9) * 0.0012, sin(time * 1.7) * 0.0018, 0) * lerpf(1, 0.12, a)
	rot += Vector3(sin(time * 1.7 + 0.6) * 0.25, sin(time * 0.9) * 0.2, 0) * lerpf(1, 0.1, a)
	var bx := sin(bob); var by := sin(bob * 2.0); var step := cos(bob) * cos(bob) # weiche Kurve ohne Knick im Schritt
	pos += Vector3(bx * 0.0075, -step * 0.0100 + 0.003, by * 0.003) * bob_amt * m
	rot += Vector3(by * 0.55, bx * 0.8, bx * 1.1) * bob_amt * m
	# Sway
	pos += Vector3(-sway.x * 0.34, sway.y * 0.30, 0) * lerpf(1, 0.22, a)
	rot += Vector3(sway.y * 60.0, sway.x * -70.0, sway.x * -110.0) * lerpf(1, 0.25, a)
	# Strafe-Neigung
	rot.z += -tilt * 2.6 * lerpf(1, 0.45, a); pos.x -= tilt * 0.004 * (1 - a)
	var im := lerpf(1.0, 0.18, a); pos += Vector3(clampf(iner.x, -0.03, 0.03), clampf(iner.y, -0.03, 0.03), clampf(iner.z, -0.035, 0.035)) * im; rot += Vector3(iner.z * 90.0 - iner.y * 120.0, iner.x * -60.0, iner.x * -170.0) * im
	# Rückstoß
	pos += Vector3(rk.x * 0.3, rk.y * 0.25, rk.z) * lerpf(1.0, 0.75, a)
	rot += Vector3(rr.x * 9.0 * lerpf(1, 0.10, a), rr.y * 5.0 * lerpf(1, 0.16, a), rr.z * 6.0 * lerpf(1, 0.5, a))
	pos.y += land * 0.1; rot.x += land * 28.0
	# Ducken, Rutschen, Sprint
	pos += Vector3(-0.012, -0.006, 0.01) * crouch * (1 - a); rot.z += 5.0 * crouch * (1 - a)
	pos += Vector3(-0.02, -0.01, 0.02) * slide_a * (1 - a); rot.z += 16.0 * slide_a * (1 - a)
	if pistol:
		pos += Vector3(-0.01, -0.03, 0.09) * sp; rot += Vector3(38, 8, 4) * sp
	else:
		pos += Vector3(-0.045, -0.062, 0.03) * sp; rot += Vector3(-17, 29, 12) * sp
	pos += Vector3(bx * 0.020, -step * 0.020, 0) * sp * bob_amt; rot += Vector3(by * 2.0, bx * 4.0, bx * 3.0) * sp * bob_amt
	# Ausrüsten
	var eq := 1.0 - ss(0, 1, equip_t)
	pos += Vector3(0.03, -0.20, 0.04) * eq; rot += Vector3(-42, 18, 22) * eq
	var so := stow * stow; pos += Vector3(-0.02, -0.22, 0.05) * so; rot += Vector3(-38, 10, -14) * so
	# Nachladen
	var lp: Vector3 = lh.P; var lf: Vector3 = lh.f; var la: Vector3 = lh.a; var ln: Vector3 = lh.n
	var lc: Array = lh.c.duplicate(); var free_hand := 0.0 # 0 = an der Waffe, 1 = abgesenkt
	if reload_t >= 0.0:
		reload_t += dt / reload_d
		var t := reload_t
		if t >= 1.0: cancel_reload()
		elif w.has("shells"):
			var tl := hump(0.0, 0.25, 0.8, 1.0, t)
			rot += Vector3(8, 6, 24) * tl; pos += Vector3(0.0, 0.015, 0.02) * tl
			var load_p := Vector3(0, -0.030, trig.z - 0.11)
			var k1 := hump(0.0, 0.32, 0.62, 1.0, t)
			lp = lp.lerp(load_p + Vector3(-0.02, lerpf(-0.10, -0.01, ss(0.25, 0.5, t)), 0), k1)
		else:
			var tl := hump(0.0, 0.14, 0.78, 1.0, t)
			var side := -1.0 if pistol else 1.0
			rot += Vector3(9, 5, 17 * side) * tl; pos += Vector3(-0.03, 0.055 if not pistol else 0.03, -0.01) * tl
			rot += Vector3(-3, 0, 6) * hump(0.16, 0.22, 0.24, 0.32, t)      # Ruck beim Entnehmen
			pos.y += 0.014 * hump(0.555, 0.60, 0.605, 0.68, t); rot.x += 3.0 * hump(0.555, 0.60, 0.605, 0.68, t)
			var mg := mag_rest + Vector3(0, -0.085, 0.0)
			var to_mag := hump(0.02, 0.17, 0.62, 0.74, t)
			var down := hump(0.24, 0.36, 0.42, 0.56, t)
			lp = lp.lerp(mg + Vector3(-0.012, -0.02, 0.0), to_mag) + Vector3(-0.08, -0.30, 0.09) * down
			lf = lf.lerp(Vector3(0.35, 0.55, -0.75), to_mag); la = la.lerp(Vector3(-0.35, 0.7, 0.4), to_mag); ln = ln.lerp(Vector3(0.9, 0.35, -0.1), to_mag)
			if mag:
				var out := ss(0.20, 0.34, t) * (1.0 - ss(0.44, 0.58, t))
				mag.position = mag_rest + Vector3(-0.05, -0.32, 0.07) * out
				mag.rotation = Vector3(0.35, 0, 0.4) * out
				mag.visible = not (t > 0.345 and t < 0.43)
			if reload_empty:
				var br := hump(0.70, 0.78, 0.86, 0.95, t)
				if pistol: rot += Vector3(4, 0, 5) * br
				else:
					rot += Vector3(0, -5, -14) * br
					lp = lp.lerp(slide_rest + Vector3(-0.055, -0.03, 0.03), hump(0.66, 0.77, 0.86, 0.96, t))
				if slide: 
					var back := ss(0.76, 0.82, t) * (1.0 - ss(0.84, 0.86, t))
					slide.position = slide_rest + Vector3(0, 0, 0.045) * maxf(back, 1.0 - ss(0.83, 0.86, t) if pistol else back)
	# Verschluss / Pumpe
	bolt_t += dt
	var bolt_hand := 0.0
	if reload_t < 0.0:
		var bk := 0.0
		if w.mode == "bolt":
			var bt := bolt_t / 0.95
			bk = ss(0.34, 0.46, bt) * (1.0 - ss(0.56, 0.70, bt))
			bolt_hand = hump(0.12, 0.30, 0.74, 0.95, bt)
			rot += Vector3(-1.5, 3, -7) * hump(0.15, 0.32, 0.72, 0.98, bt) * lerpf(1, 0.4, a)
			if slide: slide.position = slide_rest + Vector3(0, 0, 0.095) * bk; slide.rotation.z = hump(0.24, 0.34, 0.70, 0.80, bt) * 0.9
		elif w.mode == "pump":
			var pt := bolt_t / 0.62
			bk = ss(0.28, 0.48, pt) * (1.0 - ss(0.56, 0.80, pt))
			pump.position = pump_rest + Vector3(0, 0, 0.075) * bk
			lp.z += 0.075 * bk
			rot += Vector3(-3.2, 0, 3) * bk; pos.z += 0.008 * bk
		elif slide:
			bk = 1.0 - ss(0.018, 0.075, bolt_t)
			slide.position = slide_rest + Vector3(0, 0, 0.032 if pistol else 0.045) * bk * (1.0 if bolt_t < 0.08 else 0.0)
			if st.empty and pistol: slide.position = slide_rest + Vector3(0, 0, 0.032)
	# Inspizieren
	if inspect_t < 1.0:
		var i1 := hump(0.0, 0.14, 0.42, 0.56, inspect_t); var i2 := hump(0.45, 0.60, 0.85, 1.0, inspect_t)
		rot += Vector3(12, 38, 28) * i1 + Vector3(6, -34, -48) * i2
		pos += Vector3(-0.03, 0.045, -0.02) * i1 + Vector3(-0.055, 0.05, -0.02) * i2
	# Nahkampf / Wurf
	var ml := hump(0.0, 0.14, 0.55, 1.0, melee_t) if melee_t < 1.0 else 0.0
	pos += Vector3(0.10, -0.07, 0.06) * ml; rot += Vector3(12, -34, -26) * ml
	var th := hump(0.0, 0.18, 0.72, 1.0, throw_t) if throw_t < 1.0 else 0.0
	pos += Vector3(0.05, -0.045, 0.02) * th; rot += Vector3(4, -10, -20) * th
	pivot.position = pos
	pivot.basis = Basis.from_euler(Vector3(deg_to_rad(rot.x), deg_to_rad(rot.y), deg_to_rad(rot.z)))
	# --- Arme ---
	var gb := pivot.basis; var o := pivot.position
	var rf := Vector3(-0.10, 0.04, -1.0); var ra := Vector3(0.10, 1.0, 0.22)
	var rp := trig + Vector3(0.020, -0.052, 0.112)
	var rc := [38, 104, 108, 104]
	if st.trigger: rc[0] = 52
	if bolt_hand > 0.0:
		var bp := slide.position + Vector3(0.055, 0.0, 0.10) + Vector3(0.02, -0.02, 0.06)
		rp = rp.lerp(bp, bolt_hand); rf = rf.lerp(Vector3(-0.35, 0.2, -0.9), bolt_hand); ra = ra.lerp(Vector3(-0.6, 0.8, 0.2), bolt_hand)
	ik.solve("R", Vector3(0.20, -0.24, 0.10), o + gb * (rp * S), gb * rf, gb * ra, Vector3(0.55, -1.0, 0.25))
	ik.fingers("R", rc, [34, -8])
	var hp := lp - lf.normalized() * 0.082 - ln.normalized() * 0.026
	var lw := o + gb * (hp * S); var lfw := gb * lf; var law := gb * la
	if ml > 0.0:
		var j := melee_t
		var kp := Vector3(-0.22, -0.16, -0.18).lerp(Vector3(0.02, -0.05, -0.52), hump(0.10, 0.27, 0.34, 0.62, j))
		lw = lw.lerp(kp, hump(0.0, 0.10, 0.70, 1.0, j)); lfw = lfw.lerp(Vector3(0.35, 0.1, -0.93), ml); law = law.lerp(Vector3(0.6, 0.75, 0.1), ml); lc = [105, 108, 108, 105]
		knife.visible = j < 0.85
		knife.transform = Transform3D(ArmIK.frame(Vector3(-0.18, -0.12, 1), Vector3(0.2, 1, 0)), lw + lfw.normalized() * 0.085 + Vector3(0.012, 0.0, 0))
	else: knife.visible = false
	if th > 0.0:
		var j := throw_t
		var tp := Vector3(-0.26, -0.10, -0.12).lerp(Vector3(-0.08, 0.07, -0.55), ss(0.34, 0.50, j))
		tp = tp.lerp(Vector3(-0.2, -0.4, -0.3), ss(0.6, 0.85, j))
		lw = lw.lerp(tp, hump(0.0, 0.16, 0.8, 1.0, j)); lfw = lfw.lerp(Vector3(0.25, 0.75, -0.55), th); law = law.lerp(Vector3(0.9, -0.1, 0.3), th)
		if j > 0.46: lc = [20, 22, 25, 30]
	ik.solve("L", Vector3(-0.19, -0.25, 0.04), lw, lfw, law, Vector3(-0.75, -0.9, 0.2))
	ik.fingers("L", lc, lh.t)
	# Blitz
	flash_t -= dt
	if flash_t <= 0.0:
		flash_light.light_energy = move_toward(flash_light.light_energy, 0.0, dt * 60.0)
		for f in flash_parts: f.visible = false
