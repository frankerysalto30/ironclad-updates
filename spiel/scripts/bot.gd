class_name Bot
extends Soldier
## KI-Soldat: Wahrnehmung, Deckung, Feuerstöße, Granaten; Trefferzonen = Ragdoll-Knochen.

const SKINS := [["Military_Male_04", "sm005"], ["Military_Male_01", "sm002"], ["Military_Male_03", "sm004"], ["Police_Male_02", "m158"], ["Police_Male_04", "m173"]]
const PB := [
	# Knochen, Kind, Radius, Masse, Zone
	["Pelvis", "", 0.15, 12.0, "stomach"], ["Spine2", "Neck", 0.17, 18.0, "chest"], ["Head", "", 0.115, 5.0, "head"],
	["L UpperArm", "L Forearm", 0.055, 2.5, "arm"], ["R UpperArm", "R Forearm", 0.055, 2.5, "arm"], ["L Forearm", "L Hand", 0.048, 2.0, "arm"], ["R Forearm", "R Hand", 0.048, 2.0, "arm"],
	["L Thigh", "L Calf", 0.085, 7.0, "leg"], ["R Thigh", "R Calf", 0.085, 7.0, "leg"], ["L Calf", "L Foot", 0.065, 4.0, "leg"], ["R Calf", "R Foot", 0.065, 4.0, "leg"]]
const MULT := {"head": 1.0, "chest": 1.0, "stomach": 0.95, "arm": 0.85, "leg": 0.75}

var model: Node3D
var sk: Skeleton3D
var anim: AnimationPlayer
var upper: UpperBody
var sim: PhysicalBoneSimulator3D
var bones: Array[PhysicalBone3D] = []
var gun: Node3D
var wid := ""
var w := {}
var flash: Array[MeshInstance3D] = []
var flash_l: OmniLight3D
var flash_t := 0.0
var gun_kick := 0.0
var reload_a := 0.0
var lower_w := 0.0
var aim_dir := Vector3.FORWARD
var body_yaw := 0.0
var move_yaw := 0.0
var shape: CollisionShape3D
# KI
var skill := 0.5
var target: Soldier
var seen_t := 0.0        # seit wann sichtbar
var lost_t := 99.0
var last_known := Vector3.ZERO
var visible_now := false
var aim_part := 0.9
var think_t := 0.0
var path := PackedVector3Array()
var pi_ := 0
var repath := 0.0
var goal := Vector3.ZERO
var strafe := 0.0
var strafe_t := 0.0
var strafe_v := Vector3.ZERO
var retreat_t := 0.0
var burst := 0
var pause_t := 0.0
var cool := 0.0
var mag := 30
var reload_t := 0.0
var err := Vector2.ZERO
var err_v := 1.0
var nade_cd := 8.0
var flank := Vector3.ZERO
var flank_at := Vector3.ZERO
var crouch := false
var stuck_t := 0.0
var last_pos := Vector3.ZERO
var step_acc := 0.0
var react := 0.3
var spotted_until := 0.0
var cur_anim := ""
var dead_t := 0.0
var tag: Label3D
var step_h := 0.0

var suit := 0
var gcamo := 0
func setup(g: Game, tm: int, n: String, sk_i: int, look_ := []) -> void:
	if look_.size() == 3: sk_i = clampi(int(look_[0]), 0, SKINS.size() - 1); suit = int(look_[1]); gcamo = int(look_[2])
	game = g; team = tm; nick = n
	collision_layer = 2; collision_mask = 1; floor_max_angle = deg_to_rad(52); floor_snap_length = 0.4
	shape = CollisionShape3D.new(); var c := CapsuleShape3D.new(); c.radius = 0.32; c.height = 1.75; shape.shape = c; shape.position.y = 0.875; add_child(shape)
	var s: Array = SKINS[sk_i]
	model = Lib.scene("chars/" + s[0]).instantiate(); add_child(model); model.top_level = true
	sk = model.find_children("*", "Skeleton3D", true, false)[0]
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mi.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC; mi.extra_cull_margin = 1.0; mi.layers = 2
		for i in mi.mesh.get_surface_count():
			var mn := mi.mesh.surface_get_material(i).resource_name
			if "opacity" in mn or "knife" in mn:
				var tr := StandardMaterial3D.new(); tr.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; tr.albedo_color = Color(0.02, 0.02, 0.025, 0.55 if "opacity" in mn else 0.0); tr.roughness = 0.1; mi.set_surface_override_material(i, tr)
			else: mi.set_surface_override_material(i, Lib.char_material(mn, false, Color.WHITE, suit)); mats.append([mi, i, mn])
	anim = AnimationPlayer.new(); model.add_child(anim); anim.root_node = anim.get_path_to(model)
	anim.add_animation_library("", _lib()); anim.playback_default_blend_time = 0.22
	upper = UpperBody.new(); upper.bot = self; sk.add_child(upper)
	_physical()
	flash_l = OmniLight3D.new(); flash_l.light_color = Color(1, 0.72, 0.45); flash_l.omni_range = 7; flash_l.light_energy = 0; add_child(flash_l); flash_l.top_level = true
	tag = Label3D.new(); tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED; tag.text = nick; tag.font = load("res://assets/font/BarlowCondensed-SemiBold.ttf"); tag.font_size = 44; tag.outline_size = 10; tag.fixed_size = true; tag.pixel_size = 0.00055; tag.no_depth_test = false; tag.visible = false; tag.top_level = true; add_child(tag)
	model.visible = false; shape.disabled = true

# Gegnerarten im Überlebensmodus
var kind := -1
var calm := false         # Wache auf Streife (Kampagne)
var stun_t := 0.0        # betäubt durch Schockladung
var susp := 0.0          # Verdacht einer Wache
var post := Vector3.ZERO
var boomed := false
var plates: Array[Node3D] = []
var led: OmniLight3D
func mark(k: int, mhp: float) -> void:
	kind = k; max_hp = mhp; boomed = false; var d: Dictionary = Game.Survival.KINDS[k]
	dress(d.suit)
	if team == 1: nick = d.n; tag.text = d.n
	var heavy := k in [Game.Survival.PANZER, Game.Survival.JUGG, Game.Survival.ELITE]; var bomb := k == Game.Survival.SPRENGER
	if heavy and not plates.any(func(p): return p.get_meta("set") == 0): _plates()
	if bomb and led == null: _bomb()
	for p in plates: p.visible = (heavy and p.get_meta("set") == 0 and (k != Game.Survival.ELITE or p.get_meta("lite"))) or (bomb and p.get_meta("set") == 1)
	if led: led.visible = bomb
func _plate(bone: String, at: Vector3, mesh: Mesh, sc: Vector3, mat: Material, set_: int, lite: bool, rot := Vector3.ZERO) -> void:
	var i := _bone(bone); var a := BoneAttachment3D.new(); a.bone_name = sk.get_bone_name(i); sk.add_child(a); a.set_meta("set", set_); a.set_meta("lite", lite)
	var r := sk.get_bone_global_rest(i); var m := MeshInstance3D.new(); m.mesh = mesh; m.layers = 2; m.material_override = mat; m.transform = r.affine_inverse() * Transform3D(Basis.from_euler(rot) * Basis.from_scale(sc), r.origin + at); a.add_child(m); plates.append(a)
## Gewölbte Platte mit weichen Kanten, nach hinten um den Körper gebogen
static func _slab(s: Vector3, bend := 1.0) -> Mesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var U := 28; var V := 16; var pw := func(x: float, e: float) -> float: return signf(x) * pow(absf(x), e)
	for j in V + 1:
		for i in U + 1:
			var u := i * TAU / U; var v := (j / float(V) - 0.5) * PI; var c: float = pw.call(cos(v), 0.5)
			var p := Vector3(c * pw.call(cos(u), 0.45), pw.call(sin(v), 0.42), c * pw.call(sin(u), 0.7)) * s * 0.5
			p.x *= 1.0 - 0.16 * smoothstep(-0.1, 1.0, -p.y / (s.y * 0.5)); p.z -= bend * p.x * p.x * 2.6 * signf(s.z); st.set_smooth_group(0); st.add_vertex(p)
	for j in V:
		for i in U:
			var q := j * (U + 1) + i
			for k in [q, q + U + 1, q + 1, q + 1, q + U + 1, q + U + 2]: st.add_index(k)
	st.generate_normals(); return st.commit()
func _plates() -> void:
	var dk: Material = Game.Survival._dark(); var sp := SphereMesh.new(); sp.radius = 0.5; sp.height = 1.0; var one := Vector3.ONE
	_plate("Head", Vector3(0, 0.115, 0.012), sp, Vector3(0.245, 0.285, 0.29), dk, 0, false)
	var vis := StandardMaterial3D.new(); vis.albedo_color = Color(0.02, 0.02, 0.025); vis.roughness = 0.08; vis.metallic = 0.7
	_plate("Head", Vector3(0, 0.10, 0.075), sp, Vector3(0.20, 0.10, 0.175), vis, 0, false)
	_plate("Spine2", Vector3(0, -0.09, 0.245), _slab(Vector3(0.36, 0.36, 0.08)), one, dk, 0, true); _plate("Spine2", Vector3(0, -0.05, -0.16), _slab(Vector3(0.36, 0.42, 0.08), -1.0), one, dk, 0, true)
	_plate("Pelvis", Vector3(0, -0.06, 0.19), _slab(Vector3(0.20, 0.20, 0.05)), one, dk, 0, false)
	for s in ["L", "R"]:
		var x := signf(sk.get_bone_global_rest(_bone(s + " UpperArm")).origin.x)
		_plate(s + " UpperArm", Vector3(x * 0.045, 0.0, 0), _slab(Vector3(0.10, 0.20, 0.18), 0.0), one, dk, 0, true, Vector3(0, 0, x * 0.5)); _plate(s + " UpperArm", Vector3(x * 0.10, -0.12, 0), _slab(Vector3(0.06, 0.15, 0.14), 0.0), one, dk, 0, false, Vector3(0, 0, x * 0.5))
		_plate(s + " Thigh", Vector3(x * 0.03, -0.2, 0.115), _slab(Vector3(0.16, 0.27, 0.06), 3.0), one, dk, 0, false); _plate(s + " Calf", Vector3(0, -0.16, 0.095), _slab(Vector3(0.12, 0.28, 0.06), 4.0), one, dk, 0, false); _plate(s + " Calf", Vector3(0, 0.01, 0.07), sp, Vector3(0.125, 0.15, 0.08), dk, 0, true)
func _bomb() -> void:
	var c := CylinderMesh.new(); c.top_radius = 0.03; c.bottom_radius = 0.03; c.height = 0.2; var red := StandardMaterial3D.new(); red.albedo_color = Color(0.42, 0.05, 0.03); red.roughness = 0.6
	for i in 5: _plate("Spine2", Vector3((i - 2) * 0.066, -0.12, 0.175 - absf(i - 2) * 0.012), c, Vector3.ONE, red, 1, false)
	led = OmniLight3D.new(); led.light_color = Color(1, 0.12, 0.05); led.omni_range = 3.5; led.light_energy = 0.0; led.position = Vector3(0, 1.5, 0); add_child(led)
func blink() -> void: if led: led.light_energy = 3.5
var mats := []
func dress(s: int) -> void:
	if s == suit: return
	suit = s
	for q in mats: q[0].set_surface_override_material(q[1], Lib.char_material(q[2], false, Color.WHITE, s))
static var _al: AnimationLibrary
static func _lib() -> AnimationLibrary:
	if _al == null:
		var s: Node = (load("res://assets/chars/anims.glb") as PackedScene).instantiate()
		var ap: AnimationPlayer = s.find_children("*", "AnimationPlayer", true, false)[0]
		_al = AnimationLibrary.new()
		for n in ap.get_animation_list():
			var a: Animation = ap.get_animation(n).duplicate(); a.loop_mode = Animation.LOOP_LINEAR; _al.add_animation(n.get_file(), a)
		s.free()
	return _al

func _bone(n: String) -> int:
	var i := sk.find_bone("Bip01 " + n)
	return i if i >= 0 else sk.find_bone(("Bip01 " + n).replace(" ", "_"))

func _physical() -> void:
	sim = PhysicalBoneSimulator3D.new(); sk.add_child(sim)
	for q in PB:
		var i := _bone(q[0]); var b := PhysicalBone3D.new(); b.bone_name = sk.get_bone_name(i)
		var r := sk.get_bone_global_rest(i); var c := r.origin; var ax := Vector3.UP; var L: float = q[2] * 2.4
		if q[1] != "":
			var e := sk.get_bone_global_rest(_bone(q[1])).origin; c = (r.origin + e) * 0.5; ax = (e - r.origin).normalized(); L = r.origin.distance_to(e) + q[2] * 0.6
		elif q[0] == "Head": c += Vector3(0, 0.10, 0.02); L = 0.30
		else: c += Vector3(0, 0.05, 0); ax = Vector3.RIGHT; L = 0.36
		if q[0] == "Spine2": c += Vector3(0, -0.06, 0.02); ax = Vector3.UP; L = 0.52
		var sh := CollisionShape3D.new(); var cp := CapsuleShape3D.new(); cp.radius = q[2]; cp.height = maxf(L, q[2] * 2.05); sh.shape = cp; b.add_child(sh)
		var bs := FX._look(ax); var x := Transform3D(Basis(bs.x, -bs.z, bs.y).orthonormalized(), c)
		b.body_offset = r.affine_inverse() * x
		b.joint_offset = Transform3D(Basis(), x.affine_inverse() * r.origin)
		if q[0] in ["L Calf", "R Calf", "L Forearm", "R Forearm"]:
			b.joint_type = PhysicalBone3D.JOINT_TYPE_CONE; b.set("joint_constraints/swing_span", 55.0); b.set("joint_constraints/twist_span", 10.0)
		elif q[0] != "Pelvis":
			b.joint_type = PhysicalBone3D.JOINT_TYPE_CONE; b.set("joint_constraints/swing_span", 28.0 if q[0] in ["Head", "Spine2"] else 50.0); b.set("joint_constraints/twist_span", 18.0)
		b.mass = q[3]; b.friction = 0.9; b.linear_damp = 0.25; b.angular_damp = 2.2; b.collision_layer = 0; b.collision_mask = 0
		b.set_meta("bot", self); b.set_meta("part", q[4])
		sim.add_child(b); bones.append(b)
		var hl := maxf(cp.height * 0.5 - cp.radius, 0.0); var ri := r.affine_inverse()
		zones.append({bone = i, a = ri * (x * Vector3(0, hl, 0)), b = ri * (x * Vector3(0, -hl, 0)), r = q[2] + (0.02 if q[4] == "head" else 0.035), part = q[4]}); zone_xf.append(r)

# Trefferzonen werden direkt aus dem sichtbaren Skelett berechnet, unabhängig von der Ragdoll-Physik.
var zones := []
var zone_xf: Array[Transform3D] = []

func store_zones() -> void:
	for i in zones.size(): zone_xf[i] = sk.get_bone_global_pose(zones[i].bone)

var ghost_a := 0.0
func ghost(a: float) -> void:
	if absf(a - ghost_a) < 0.004 and a > 0.0: return
	ghost_a = a if a > 0.01 else 0.0
	for mi in model.find_children("*", "GeometryInstance3D", true, false): mi.transparency = ghost_a
	if gun: for mi in gun.find_children("*", "GeometryInstance3D", true, false): mi.transparency = ghost_a
## Erster Treffer auf der Strecke o + d * len: {t, part, pos} oder leer
func hit_ray(o: Vector3, d: Vector3, length: float) -> Dictionary:
	var c := global_position + Vector3.UP * 0.95; var k := clampf((c - o).dot(d), 0.0, length)
	if (o + d * k).distance_to(c) > 1.5: return {}
	var best := {}; var bt := 1e9; var e := o + d * length; var gx := sk.global_transform
	for i in zones.size():
		var z: Dictionary = zones[i]; var x := gx * zone_xf[i]
		var q := Geometry3D.get_closest_points_between_segments(o, e, x * z.a, x * z.b); var dd := q[0].distance_to(q[1])
		var zr: float = z.r * (2.0 if z.part == "head" and game.mu.has("kopf") else 1.0)
		if dd < zr:
			var t := (q[0] - o).dot(d) - sqrt(zr * zr - dd * dd)
			if t < bt: bt = t; best = {t = maxf(t, 0.0), part = z.part}
	if best.is_empty():
		var top := 0.95 if crouch else 1.35
		var q := Geometry3D.get_closest_points_between_segments(o, e, global_position + Vector3.UP * 0.35, global_position + Vector3.UP * top)
		if q[0].distance_to(q[1]) < 0.17: best = {t = maxf((q[0] - o).dot(d) - 0.12, 0.0), part = "chest" if q[1].y - global_position.y > 0.8 else "leg"}
	if not best.is_empty(): best.pos = o + d * best.t
	return best

func equip(id: String) -> void:
	wid = id; w = Weapons.LIST[id]; mag = w.mag
	if gun: gun.queue_free()
	gun = Lib.gun_model(w.file, gcamo); model.add_child(gun); gun.top_level = true
	for mi: MeshInstance3D in gun.find_children("*", "MeshInstance3D", true, false): mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; mi.layers = 2; mi.visibility_range_end = 70
	var top := Lib.part(gun, "Attach_Scope")
	if w.optic != "" and top:
		var o := Lib.gun_model(w.optic); gun.add_child(o); o.position = top.position
	var am := Lib.part(gun, "Attach_Muzzle"); var bb := Lib.part(gun, "Body") as MeshInstance3D
	muzzle = am.position if am else Vector3(0, 0.02, bb.position.z + bb.get_aabb().position.z); muzzle.z = minf(muzzle.z, bb.position.z + bb.get_aabb().position.z)
	upper.w = w; upper.trig = Lib.part(gun, "Trigger").position; upper.lh = Lib.left_hand(gun, w, muzzle, 0, false); upper.gun = gun
	flash.clear()
	for i in 3:
		var fm := MeshInstance3D.new(); var q := QuadMesh.new(); var mt := ShaderMaterial.new(); mt.shader = preload("res://shaders/flash.gdshader"); mt.set_shader_parameter("noise_tex", Lib.noise())
		if i < 2: q.size = Vector2(0.5, 0.22); q.center_offset = Vector3(0.25, 0, 0); fm.basis = Basis(Vector3.UP, PI / 2) * Basis(Vector3.RIGHT, i * PI / 2)
		else: q.size = Vector2(0.45, 0.45); mt.set_shader_parameter("front", true)
		fm.mesh = q; fm.material_override = mt; fm.position = muzzle; fm.visible = false; fm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; gun.add_child(fm); flash.append(fm)
var muzzle := Vector3.ZERO

func look() -> Vector3: return aim_dir
func wid_now() -> String: return wid if wid else "m4"
func net_flags() -> int: return 1 | (2 if crouch else 0) | (4 if reload_a > 0.3 else 0) | (8 if lower_w < 0.5 else 0)

# Figuren anderer PCs folgen den empfangenen Zuständen
var np := Vector3.ZERO
var nv := Vector3.ZERO
var na := Vector3.FORWARD
var nf := 9
var nage := 0.0
func net_state(p: Vector3, v: Vector3, a: Vector3, f: int, h: float, id: String) -> void:
	np = p; nv = v; na = a; nf = f; nage = 0.0; hp = maxf(1.0, h * max_hp)
	if id != wid: equip(id)
func _puppet(dt: float) -> void:
	nage += dt; var t := np + nv * minf(nage, 0.2)
	if global_position.distance_to(t) > 3.0: global_position = t; reset_physics_interpolation()
	else: global_position = global_position.lerp(t, 1.0 - exp(-dt * 16.0))
	velocity = nv if nage < 0.6 else Vector3.ZERO; crouch = nf & 2 != 0
	aim_dir = aim_dir.lerp(na, 1.0 - exp(-dt * 20.0)).normalized() if aim_dir.dot(na) > -0.9 else na.normalized()
	visible_now = nf & 8 != 0; lost_t = 0.0 if visible_now else 99.0; reload_a = move_toward(reload_a, 1.0 if nf & 4 else 0.0, dt * 4.0)
	var h := Vector2(velocity.x, velocity.z).length(); step_acc += h * dt
	if step_acc > 2.0:
		step_acc = 0
		if h > 2.5 and absf(nv.y) < 1.5: Lib.play3d(game, "step_%d" % (randi() % 10), global_position, -4 if h > 5.2 else -13, 24)

func spawn(pos: Vector3, face_: float, id := "") -> void:
	face = face_; np = pos; nv = Vector3.ZERO; nf = 9; nage = 0.0; na = Basis(Vector3.UP, face_) * Vector3.FORWARD; reload_a = 0.0
	sim.physical_bones_stop_simulation(); sim.active = false
	for b in bones: b.collision_layer = 0; b.collision_mask = 0
	sk.reset_bone_poses()
	global_position = pos; reset_physics_interpolation(); velocity = Vector3.ZERO; hp = max_hp; alive = true; streak = 0; body_yaw = face_; aim_dir = Basis(Vector3.UP, face_) * Vector3.FORWARD
	target = null; lost_t = 99; path = PackedVector3Array(); goal = Vector3.ZERO; reload_t = 0; retreat_t = 0; crouch = false; visible_now = false; dead_t = 0; spawn_t = now(); nade_cd = randf_range(6, 16)
	equip(id if id != "" else game.bot_weapon(self)); upper.active = true; upper.influence = 1.0; model.visible = true; model.global_position = pos; shape.disabled = false; anim.play("idle"); cur_anim = "idle"
	step_h = pos.y; lower_w = 1.0; fl = Vector3.ZERO; fl_v = Vector3.ZERO

func eye() -> Vector3: return global_position + Vector3.UP * (1.58 if not crouch else 1.05)
func chest() -> Vector3: return global_position + Vector3.UP * (1.22 if not crouch else 0.8)

# Sichtbares Zusammenzucken, abklingend als Feder
var fl := Vector3.ZERO
var fl_v := Vector3.ZERO
func flinch(dir: Vector3, part: String, dmg: float) -> void:
	var l := sk.global_basis.orthonormalized().inverse() * dir; var k := clampf(dmg / 32.0, 0.5, 2.2) * {"head": 1.5, "chest": 1.0, "stomach": 0.9, "arm": 0.7, "leg": 0.5}[part] as float
	fl_v += (Vector3.UP.cross(l) * 7.5 + Vector3.UP * randf_range(-3.0, 3.0)) * k
	if kind == Game.Survival.JUGG: fl_v *= 0.4
	elif not puppet: velocity *= 0.6
func hurt(dmg: float, from: Soldier, part: String, dir: Vector3, weapon: String, pos: Vector3) -> bool:
	if not alive or now() - spawn_t < 1.2: return false
	hp -= dmg; last_hurt = now(); gun_kick = 1.0
	if calm and hp > 0.0: calm = false; game.cp.raise(self)
	if from and from != self and from.team != team:
		if target == null or not visible_now: target = from; last_known = from.global_position; lost_t = 0.5; goal = Vector3.ZERO
		if hp < 45 and randf() < 0.45 and retreat_t <= 0 and not kind in [Game.Survival.SPRENGER, Game.Survival.JUGG]: _retreat()
	if hp <= 0.0:
		_die(dir, dmg, pos); game.died(self, from, weapon, part == "head"); return true
	return false

func _die(dir: Vector3, dmg: float, pos: Vector3) -> void:
	hit_dir = dir; hit_dmg = dmg; hit_pos = pos
	alive = false; dead_t = 0; tag.visible = false; shape.disabled = true
	for f in flash: f.visible = false
	if led: led.visible = false
	flash_l.light_energy = 0
	game.drop_gun(wid, gcamo, gun.global_position); gun.visible = false; upper.active = false
	Lib.play3d(game, "death_%d" % (randi() % 11), chest(), -2, 30, 0.95)
	for b in bones: b.collision_layer = 8; b.collision_mask = 1
	sim.active = true; sim.physical_bones_start_simulation()
	# Körper genau dorthin setzen, wo die Figur gerade steht (wichtig ab dem zweiten Leben)
	for i in bones.size():
		var gt := sk.global_transform * zone_xf[i] * bones[i].body_offset
		bones[i].global_transform = gt; bones[i].reset_physics_interpolation(); PhysicsServer3D.body_set_state(bones[i].get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, gt)
	var near: PhysicalBone3D = bones[1]; var bd := 9.0
	for b in bones:
		b.linear_velocity = velocity * 0.9
		var d := b.global_position.distance_to(pos)
		if d < bd: bd = d; near = b
	near.apply_central_impulse(dir * clampf(dmg * 0.55, 14, 70)); bones[1].apply_central_impulse(dir * clampf(dmg * 0.35, 8, 60) + Vector3.UP * (6 if dmg < 120 else 40))

# ---------------------------------------------------------------- KI
func _physics_process(dt: float) -> void:
	if not alive:
		dead_t += dt
		if dead_t > 9.0 and dead_t < 90.0 and model.visible: model.visible = false; sim.physical_bones_stop_simulation(); sim.active = false
		return
	if game.paused or game.rp.on: return
	if puppet: _puppet(dt); return
	stun_t -= dt
	if stun_t > 0.0 and is_on_floor():
		velocity = Vector3(0, -0.5, 0); aim_dir = aim_dir.lerp((Basis(Vector3.UP, body_yaw) * Vector3.FORWARD + Vector3(sin(now() * 5.0) * 0.3, -0.9, 0)).normalized(), 1.0 - exp(-dt * 6.0)).normalized(); crouch = true; return
	think_t -= dt; cool -= dt; pause_t -= dt; nade_cd -= dt; retreat_t -= dt; strafe_t -= dt; repath -= dt
	if think_t <= 0.0: think_t = randf_range(0.09, 0.15); _think()
	if visible_now: seen_t += dt; lost_t = 0.0
	else: seen_t = maxf(0.0, seen_t - dt * 2.0); lost_t += dt
	if reload_t > 0.0:
		reload_t -= dt; reload_a = clampf(minf(reload_t, w.reload - reload_t) * 4.0, 0, 1)
		if reload_t <= 0.0: mag = w.mag; reload_a = 0
	elif mag <= 0: reload_t = w.reload; Lib.play3d(game, "mag_out", chest(), -4, 18)
	var bomb := kind == Game.Survival.SPRENGER
	if bomb: visible_now = false; crouch = false; retreat_t = 0.0; lost_t = 99.0
	var mv := _move_dir(dt) if not bomb else _charge()
	var fight := visible_now or lost_t < 1.6
	var spd := 3.0 if fight else (1.35 if calm else 5.4)
	if retreat_t > 0: spd = 5.6
	elif crouch: spd = 0.0 if fight else 1.6
	if not game.frozen: mv = mv * spd * float(w.move) * (Game.Survival.KINDS[kind].spd if kind >= 0 else 1.0) * (game.mt.speed(self) if game.mu else 1.0)
	else: mv = Vector3.ZERO
	var h := Vector2(velocity.x, velocity.z).move_toward(Vector2(mv.x, mv.z), 26 * dt); velocity.x = h.x; velocity.z = h.y
	velocity.y = velocity.y - 14 * dt if not is_on_floor() else -0.5
	move_and_slide()
	_aim(dt)
	if not game.frozen: _shoot()
	# Schritte
	step_acc += h.length() * dt
	if step_acc > 2.0:
		step_acc = 0
		if h.length() > 2.5: Lib.play3d(game, "step_%d" % (randi() % 10), global_position, -6 if h.length() > 4 else -14, 22)
	if global_position.y < -5: hurt(999, null, "fall", Vector3.UP, "Sturz", global_position)

func _think() -> void:
	var best: Soldier = null; var bs := 1e9
	for s: Soldier in game.soldiers:
		if s.team == team or not s.alive: continue
		var v := s.chest() - eye(); var d := v.length()
		if d > lerpf(48.0, 85.0, skill) or (d > 24.0 and game.mu.has("nebel")) or (d > 40.0 and game.mu.has("sturm")): continue
		if calm and (d > (17.0 if s is Player and s.crouching else 27.0) or (d > 1.8 and aim_dir.angle_to(v) > 0.8)): continue
		var close := d < 4.5; var ang := aim_dir.angle_to(v)
		var aware := (s == target and lost_t < 3.0) or now() - last_hurt < 0.6
		if not close and ang > (lerpf(0.85, 1.2, skill) if not aware else 2.6): continue
		var sc := d * (0.7 if s == target else 1.0)
		if sc < bs and _sees(s): bs = sc; best = s
	if calm:
		susp = susp + (0.03 if best is Player and best.crouching else 0.05) * lerpf(1.7, 0.35, clampf(eye().distance_to(best.chest()) / 25.0, 0, 1)) * lerpf(0.7, 1.3, skill) if best else maxf(0.0, susp - 0.05)
		if susp < 0.5: visible_now = false; crouch = false; return
		calm = false; game.cp.raise(self)
	if best:
		if best != target or lost_t > 1.5:
			seen_t = 0.0; react = lerpf(0.95, 0.15, pow(skill, 0.7)) * randf_range(0.8, 1.3) + clampf(eye().distance_to(best.chest()) / 160.0, 0, 0.3); err_v = 1.0; err = Vector2.from_angle(randf() * TAU); aim_part = 0.92 if randf() < 0.12 + skill * 0.2 else randf_range(0.55, 0.78)
		target = best; visible_now = true; last_known = best.global_position
	else: visible_now = false
	if visible_now: flank = Vector3.ZERO
	if target and not target.alive: target = null; visible_now = false; lost_t = 99; goal = Vector3.ZERO
	# Granate auf letzte Position
	if target and not visible_now and lost_t > 0.8 and lost_t < 5 and nade_cd <= 0 and skill > 0.2 and is_on_floor():
		var d := global_position.distance_to(last_known)
		if d > 9 and d < 27 and randf() < 0.25: _nade(last_known)
	# Vor Granaten fliehen
	for g: Grenade in game.grenades:
		if g.kind == "frag" and g.global_position.distance_to(global_position) < 5.0 and retreat_t <= 0: _retreat(g.global_position)
	if fmod(now() + get_instance_id() % 7, 3.0) < 0.12: crouch = visible_now and randf() < 0.28 and w.cls != "Maschinenpistole"
	if not visible_now and lost_t > 1.0: crouch = false

func _sees(s: Soldier) -> bool:
	if not game.los(eye(), s.chest()) and not game.los(eye(), s.eye()): return false
	return not game.fx.smoke_blocks(eye(), s.chest())

func _nade(p: Vector3) -> void:
	nade_cd = randf_range(16, 32) * lerpf(1.7, 0.7, skill); var o := eye() + aim_dir * 0.4 + Vector3.UP * 0.15; var d := p - o; var fl := Vector2(d.x, d.z).length(); var t := clampf(fl / 13.0, 0.6, 1.7)
	Grenade.throw(game, self, "frag", o, Vector3(d.x / t, d.y / t + 4.9 * t, d.z / t) * 0.93, 2.4)

func _retreat(from := Vector3.INF) -> void:
	var th := from if from != Vector3.INF else (target.eye() if target else global_position)
	var best := Vector3.INF; var bs := -1e9
	for i in 9:
		var a = randf() * TAU; var p = game.nav_point(global_position + Vector3(cos(a), 0, sin(a)) * randf_range(4, 11))
		var sc = p.distance_to(th) * 0.4 - p.distance_to(global_position) * 0.5 + (14.0 if not game.los(th + Vector3.UP * 0.2, p + Vector3.UP * 1.0) else 0.0)
		if sc > bs: bs = sc; best = p
	if best != Vector3.INF: retreat_t = 2.4; goal = best; _path(best)

func _path(p: Vector3) -> void:
	path = NavigationServer3D.map_get_path(get_world_3d().navigation_map, global_position, p, true); pi_ = 1; repath = randf_range(1.2, 2.2)

func _move_dir(dt: float) -> Vector3:
	# Festgefahren?
	stuck_t += dt
	if stuck_t > 0.9:
		if global_position.distance_to(last_pos) < 0.35 and not crouch and not visible_now and not game.frozen: goal = Vector3.ZERO; path = PackedVector3Array(); strafe_v = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized(); strafe_t = 0.4
		stuck_t = 0; last_pos = global_position
	if retreat_t > 0.0: return _follow()
	if visible_now and target:
		var v := target.global_position - global_position; v.y = 0; var d := v.length(); v = v.normalized()
		var ideal: float = {"Maschinenpistole": 11.0, "Schrotflinte": 6.0, "Scharfschützengewehr": 45.0, "Pistole": 12.0}.get(w.cls, 20.0)
		if strafe_t <= 0.0:
			strafe_t = randf_range(0.5, 1.5); var side := v.cross(Vector3.UP) * (1.0 if randf() < 0.5 else -1.0)
			strafe_v = side * randf_range(0.4, 1.0) if randf() < 0.55 + skill * 0.3 else Vector3.ZERO
			if d > ideal * 1.3: strafe_v += v * 0.9
			elif d < ideal * 0.4: strafe_v -= v * 0.5
			var chk := global_position + strafe_v.normalized() * 1.0
			if game.nav_point(chk).distance_to(chk) > 0.7 or game.nav_point(chk).y < global_position.y - 0.6: strafe_v = Vector3.ZERO
		return strafe_v.limit_length(1.0)
	if strafe_t > 0.0 and path.is_empty(): return strafe_v
	if target and lost_t < 9.0:
		# Gute Gegner kommen von der Seite statt geradeaus
		if lost_t > 1.6 and flank_at != last_known and skill > 0.55 and randf() < skill:
			flank_at = last_known; var v := last_known - global_position; v.y = 0
			if v.length() > 9.0: flank = game.nav_point(last_known + v.normalized().cross(Vector3.UP) * (11.0 if randf() < 0.5 else -11.0))
		if flank != Vector3.ZERO and (global_position.distance_to(flank) < 2.0 or lost_t > 6.0): flank = Vector3.ZERO; repath = 0.0
		if repath <= 0.0 or path.is_empty(): goal = flank if flank != Vector3.ZERO else last_known; _path(goal)
		if global_position.distance_to(last_known) < 1.8: target = null; goal = Vector3.ZERO
	elif goal == Vector3.ZERO or global_position.distance_to(goal) < 2.0 or path.is_empty():
		goal = game.objective(self); _path(goal)
	elif repath <= 0.0: _path(goal)
	return _follow()

## Sprengstoffträger laufen direkt auf den nächsten Gegner zu.
func _charge() -> Vector3:
	var t: Soldier = null; var bd := 1e9
	for s: Soldier in game.soldiers:
		if s.team != team and s.alive and s.global_position.distance_to(global_position) < bd: t = s; bd = s.global_position.distance_to(global_position)
	if t == null: return Vector3.ZERO
	if bd < 2.2 and now() - spawn_t > 1.0: game.sv.blow(self); return Vector3.ZERO
	if repath <= 0.0 or path.is_empty(): _path(t.global_position); repath = 0.6
	return _follow()

func _follow() -> Vector3:
	while pi_ < path.size():
		var v := path[pi_] - global_position; v.y = 0
		if v.length() < 0.45: pi_ += 1
		else:
			var d := v.normalized()
			# Mitspielern ausweichen
			for s: Soldier in game.soldiers:
				if s != self and s.alive:
					var o := global_position - s.global_position; o.y = 0
					if o.length() < 1.1 and o.length() > 0.01: d += o.normalized() * 0.7
			return d.normalized()
	path = PackedVector3Array(); return Vector3.ZERO

func _aim(dt: float) -> void:
	var want: Vector3; var spd := 7.0
	if target and (visible_now or lost_t < 1.4):
		var tp := target.global_position if visible_now else last_known
		var hgt := (target.eye().y - target.global_position.y)
		var o := eye(); var p := tp + Vector3.UP * hgt * aim_part
		if visible_now: p += target.velocity * 0.03 * skill
		err_v = move_toward(err_v, 0.16, dt * lerpf(0.32, 1.45, skill)); err = err.rotated(dt * 1.7)
		var sp := deg_to_rad(lerpf(6.6, 1.9, skill)) * err_v * (1.0 + target.velocity.length() * 0.09)
		want = (p - o).normalized(); var b := FX._look(want); want = (want + b.x * err.x * sp + b.y * err.y * sp * 0.6).normalized(); spd = lerpf(7, 15, skill)
	else:
		var v := velocity; v.y = 0
		if pi_ + 1 < path.size(): v = (path[mini(pi_ + 1, path.size() - 1)] - global_position); v.y = 0
		want = v.normalized() if v.length() > 0.3 else aim_dir; want.y = 0; want = want.normalized() if want.length() > 0.1 else Vector3.FORWARD; spd = 5.0
	aim_dir = aim_dir.lerp(want, 1.0 - exp(-dt * spd)).normalized() if aim_dir.dot(want) > -0.9 else aim_dir.rotated(Vector3.UP, 0.25).normalized()

func _shoot() -> void:
	if not visible_now or not target or reload_t > 0 or mag <= 0 or seen_t < react or cool > 0 or pause_t > 0 or lower_w > 0.35: return
	var v := (target.chest() - eye()); var d := v.length()
	if aim_dir.angle_to(v) > deg_to_rad(9.0): return
	if game.friend_in_line(self, eye(), aim_dir, d): strafe_t = 0; return
	if burst <= 0:
		burst = randi_range(3, 6) if d > 22 else randi_range(4, int(lerpf(6, 13, skill)))
		if w.mode == "burst": burst = w.burst
		elif w.mode != "auto": burst = 1
		elif w.has("bot"): burst += int(w.bot)
	burst -= 1; mag -= 1; cool = 60.0 / w.rpm; last_shot = now()
	if burst <= 0: pause_t = randf_range(0.18, 0.55) * lerpf(3.0, 0.7, skill) + (randf_range(0.3, 0.8) if w.mode in ["bolt", "pump"] else 0.0)
	var mz := gun.global_transform * muzzle; var b := FX._look(aim_dir)
	for i in w.get("pellets", 1):
		var r := randf() * deg_to_rad(0.55 if not w.has("pellets") else 3.0); var an := randf() * TAU
		game.shoot(self, eye(), (aim_dir + b.x * cos(an) * r + b.y * sin(an) * r).normalized(), w, wid, mz, i == 0)
	shot_fx(mz)
	game.heard(self, 38); spotted_until = now() + 1.6

func shot_fx(mz: Vector3, quiet := false) -> void:
	gun_kick = 1.0; flash_t = 0.05; game.fx.emit("mz", mz, aim_dir)
	for f in flash: f.visible = true; (f.material_override as ShaderMaterial).set_shader_parameter("seed", randf())
	flash_l.global_position = mz + aim_dir * 0.2; flash_l.light_energy = 1.3 if not quiet else 0.2
	var pd = game.player.eye().distance_to(mz) if game.player else 0.0
	if quiet: Lib.play3d(game, "fire_%s_%d" % [w.snd, randi() % 3], mz, -4, 30, 1.25, "Quiet"); return
	Lib.play3d(game, "fire_%s_%d" % [w.snd, randi() % 3], mz, 3, 95, 1.0, "Guns")
	if pd > 28: Lib.play3d(game, "far_%s" % w.snd, mz, -2, 190)

func _process(dt: float) -> void:
	if not alive or game.paused: return
	var p := get_global_transform_interpolated().origin; step_h = lerpf(step_h, p.y, 1.0 - exp(-dt * 18.0))
	if absf(step_h - p.y) > 0.6: step_h = p.y
	var v := Vector3(velocity.x, 0, velocity.z); var sp := v.length(); var ay := atan2(-aim_dir.x, -aim_dir.z)
	var back := false; var ty := ay
	if sp > 0.6:
		var my := atan2(-v.x, -v.z); var df := angle_difference(ay, my)
		if absf(df) > 2.0: back = true; df = angle_difference(ay, my + PI)
		ty = ay + clampf(df, -1.35, 1.35)
	elif absf(angle_difference(body_yaw, ay)) < 0.7: ty = body_yaw
	body_yaw = lerp_angle(body_yaw, ty, 1.0 - exp(-dt * 11.0))
	model.global_transform = Transform3D(Basis(Vector3.UP, body_yaw + PI), Vector3(p.x, step_h, p.z))
	var a := "idle"; var rate := 1.0
	if crouch and sp < 0.6: a = "crouch"
	elif sp > 4.4: a = "sprint" if sp > 5.6 else "run"; rate = sp / (5.84 if a == "sprint" else 3.6)
	elif sp > 2.2: a = "run"; rate = sp / 2.88
	elif sp > 0.5: a = "walk"; rate = sp / 1.5
	if a != cur_anim: anim.play(a, 0.2); cur_anim = a
	anim.speed_scale = clampf(rate, 0.5, 1.7) * (-1.0 if back else 1.0)
	var low := 0.0 if not calm and (visible_now or lost_t < 2.5 or sp < 3.8) else 1.0
	lower_w = move_toward(lower_w, low, dt * 3.6)
	for i in 2: fl_v += (-fl * 210.0 - fl_v * 17.0) * minf(dt, 0.033) * 0.5; fl += fl_v * minf(dt, 0.033) * 0.5
	fl = fl.limit_length(0.7)
	flash_t -= dt
	if led and led.visible: led.light_energy *= exp(-dt * 9.0)
	if flash_t <= 0:
		flash_l.light_energy = 0
		for f in flash: f.visible = false
	# Namensschild für Verbündete
	var pl = game.player; var ally = pl and pl.team == team
	var show_t := false
	if pl and pl.alive and not game.rp.on:
		var to = chest() - pl.cam.global_position; var fw = -pl.cam.global_basis.z
		show_t = (ally and to.length() < 45) or (not ally and fw.angle_to(to) < 0.035 and to.length() < 40 and visible_from_player())
	tag.visible = show_t; tag.global_position = p + Vector3.UP * (2.08 if not crouch else 1.5); tag.modulate = Color(0.45, 0.8, 1.0, 0.9) if ally else Color(1.0, 0.32, 0.25); tag.no_depth_test = ally

func visible_from_player() -> bool: return game.los(game.player.cam.global_position, chest())
