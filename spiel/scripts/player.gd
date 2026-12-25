class_name Player
extends Soldier

const WALK := 4.7
const SPRINT := 7.0
const CROUCH := 2.5

var cam: Camera3D
var head: Node3D
var vm: ViewModel
var shape: CollisionShape3D
var cap: CapsuleShape3D
var yaw := 0.0
var pitch := 0.0
var ads := 0.0
var want_ads := false
var crouching := false
var sprinting := false
var sprint_on := false      # Sprint per Umschalttaste eingerastet
var worn := []               # zuletzt ausgerüstete Klasse
var sliding := 0.0
var slide_dir := Vector3.ZERO
var height := 1.8
var guns := []       # [{id, mag, res, camo}]
var cur := 0
var cool := 0.0
var reloading := 0.0
var reload_full := 0.0
var switching := 0.0
var switch_to := -1
var semi_lock := false
var spread := 0.0
var kick := Vector2.ZERO        # aufgelaufener Rückstoß
var kick_v := Vector2.ZERO
var shots := 0
var frags := 2
var smokes := 1
var throwing := 0.0
var cook := -1.0
var melee := 0.0
var look_v := Vector2.ZERO
var shake := 0.0
var breath := 1.0
var holding := false
var step_acc := 0.0
var was_ground := true
var fall_v := 0.0
var mantle_t := -1.0
var mantle_a := Vector3.ZERO
var mantle_b := Vector3.ZERO
var jug := 0.0
var armor := 0.0             # Schutzweste im Überlebensmodus
var death_cam := Vector3.ZERO
var killer: Soldier
var air_t := 0.0
var cam_roll := 0.0
var coyote := 0.0
var fov_k := 0.0             # kurzer Ruck im Sichtfeld beim Schuss
var jump_buf := 0.0
var fired := 0          # für die Auswertung am Ende
var landed := 0
var lamp: SpotLight3D
var lamp_on := true
var dot: MeshInstance3D
var swap_t := -9.0
var hook := Vector3.INF     # Enterhaken
var hook_t := 0.0
var ledge := Vector3.INF
var soft := false           # nächster Aufprall tut nicht weh
var blocked := false     # Menü offen, während das Gefecht online weiterläuft
var auto_drive := {}   # für automatische Tests

func _ready() -> void:
	is_player = true
	collision_layer = 2; collision_mask = 1
	floor_max_angle = deg_to_rad(52); floor_snap_length = 0.35
	cap = CapsuleShape3D.new(); cap.radius = 0.34; cap.height = 1.8
	shape = CollisionShape3D.new(); shape.shape = cap; shape.position.y = 0.9; add_child(shape)
	head = Node3D.new(); head.top_level = true; add_child(head)
	head.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cam = Camera3D.new(); cam.near = 0.025; cam.far = 500; head.add_child(cam)
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	vm = ViewModel.new(); cam.add_child(vm)
	lamp = SpotLight3D.new(); lamp.light_color = Color(1, 0.96, 0.88); lamp.light_energy = 7.0; lamp.spot_range = 34; lamp.spot_angle = 19; lamp.spot_angle_attenuation = 0.8; lamp.shadow_enabled = true; lamp.light_volumetric_fog_energy = 0.4; lamp.light_cull_mask = 0xFFFFFFFB; lamp.position = Vector3(0.12, -0.1, -0.35); lamp.visible = false; cam.add_child(lamp)
	dot = MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 0.5; sm.height = 1.0; sm.radial_segments = 12; sm.rings = 6; dot.mesh = sm; dot.top_level = true; dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; dot.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var dm := StandardMaterial3D.new(); dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; dm.albedo_color = Color(1, 0.06, 0.04); dm.emission_enabled = true; dm.emission = Color(1, 0.05, 0.03); dm.emission_energy_multiplier = 6.0; dot.material_override = dm; dot.visible = false; add_child(dot)
	cam.current = true

func look() -> Vector3: return -cam.global_basis.z
func wid_now() -> String: return guns[cur].id if guns.size() else "m4"
func net_flags() -> int: return 1 | (2 if crouching else 0) | (4 if reloading > 0 else 0) | (8 if not (sprinting and vm.sprint > 0.4) else 0)

func spawn(pos: Vector3, face_: float, _id := "") -> void:
	face = face_
	global_position = pos; reset_physics_interpolation(); velocity = Vector3.ZERO; yaw = face_; pitch = 0
	max_hp = base_hp(); hp = max_hp; armor = 0.0; alive = true; streak = 0; jug = 0; crouching = false; sliding = 0; ads = 0; mantle_t = -1; killer = null
	frags = 2; smokes = 1; throwing = 0; cook = -1; melee = 0; reloading = 0; switching = 0; cool = 0; kick = Vector2.ZERO; height = 1.8
	hook = Vector3.INF; soft = false; sprint_on = false; worn = _want()
	if game.sv == null or guns.is_empty(): guns = [_gun(worn[0], worn[2]), _gun(worn[1], worn[2])]
	else:
		for q in guns: var e := Weapons.eff(q.id, q.att); q.mag = e.mag; q.res = maxi(q.res, e.mag * 2)   # Gekauftes bleibt erhalten
	if game.mode == Game.Modes.GG: guns = [_gun(Game.Modes.ladder(game.teams[team]), worn[2])]
	if game.mu and game.sv == null and game.mode != Game.Modes.GG:
		var a: String = game.mt.gun_for(guns[0].id); var b: String = game.mt.gun_for(guns[1].id, true); if a != guns[0].id or b != guns[1].id: guns = [_gun(a, worn[2])] if a == b else [_gun(a, worn[2]), _gun(b, worn[2])]
		if game.mu.has("messer"): for q in guns: q.res = 0
	cur = 0; vm.dress(); vm.visible = true; vm.setup(guns[0].id, guns[0].camo, guns[0].att); spawn_t = now(); shape.disabled = false

func perk(k: String) -> bool: return game.sv != null and game.sv.perks.has(k)
func card(k: String) -> int: return game.sv.ev.lvl(k) if game.sv else 0
func base_hp() -> float: return (150.0 if perk("hp") else 100.0) + 20.0 * card("hp")
func _gun(id: String, camo: int) -> Dictionary:
	var a := Settings.att(id); var w := Weapons.eff(id, a)
	return {id = id, mag = w.mag, res = w.res, camo = camo, att = a}
func _want() -> Array: return [Settings.primary, Settings.secondary, Settings.camo, Settings.att(Settings.primary), Settings.att(Settings.secondary), Settings.suit]

## Übernimmt im Klasseneditor geänderte Waffen sofort.
func apply_loadout() -> void:
	var want := _want()
	if not alive or worn == want or game.mu.has("pistole") or game.mu.has("scharf") or game.mu.has("zufall") or game.mu.has("messer") or game.sv or (game.cp and game.cp.arms) or game.mode == Game.Modes.GG: return
	for i in 2:
		if worn[i] != want[i]: guns[i] = _gun(want[i], want[2]); cur = i
		elif worn[3 + i] != want[3 + i] and guns[i].id == want[i]:
			# Nur Aufsätze getauscht: die Munition bleibt, wie sie war.
			var o: Dictionary = guns[i]; guns[i] = _gun(want[i], want[2]); guns[i].mag = mini(o.mag, guns[i].mag); guns[i].res = mini(o.res + maxi(0, o.mag - guns[i].mag), guns[i].res); cur = i
		elif worn[2] != want[2]: guns[i].camo = want[2]
	vm.dress(); worn = want; reloading = 0; switching = 0; switch_to = -1; cook = -1; shots = 0; cool = 0.25; ads = 0
	vm.cancel_reload(); vm.setup(gun().id, gun().camo, gun().att); Lib.play2d(game, "bolt", -5)

## Waffenspiel: sofort die nächste Waffe in die Hand
func give(id: String) -> void:
	guns = [_gun(id, Settings.camo)]; cur = 0; reloading = 0; switching = 0; switch_to = -1; cook = -1; shots = 0; burst = 0; cool = 0.18; semi_lock = true
	vm.cancel_reload(); vm.setup(gun().id, gun().camo, gun().att); Lib.play2d(game, "bolt", -5)
func gun() -> Dictionary: return guns[cur]
func wd() -> Dictionary: return Weapons.eff(guns[cur].id, guns[cur].att)
func eye() -> Vector3: return cam.global_position if alive else global_position + Vector3.UP
func chest() -> Vector3: return global_position + Vector3.UP * (height * 0.68)

func _input(e: InputEvent) -> void:
	if not game or game.paused: return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and alive:
		var k: float = Settings.sens * 0.0011
		if ads > 0.4: k *= (tan(deg_to_rad(cam.fov) * 0.5) / tan(deg_to_rad(Settings.vfov()) * 0.5)) * Settings.ads_sens
		yaw -= e.relative.x * k; pitch = clampf(pitch - e.relative.y * k * (-1.0 if Settings.invert else 1.0), -1.5, 1.5)
		look_v += e.relative

func act(a: String) -> bool:
	if blocked: return false
	return Input.is_action_pressed(a) if auto_drive.is_empty() else auto_drive.get(a, false)
func just(a: String) -> bool:
	if blocked: return false
	if auto_drive.is_empty(): return Input.is_action_just_pressed(a)
	var v: bool = auto_drive.get(a, false)
	var o: bool = auto_drive.get("_" + a, false); auto_drive["_" + a] = v
	return v and not o

## Kommt man von hier frei hoch und hinüber zur Kante?
func _reach() -> bool:
	var d := global_position.distance_to(ledge)
	if d < 2.6: return true
	if d > 7.0: return false
	var a := global_position + Vector3.UP * 0.9; var b := Vector3(a.x, maxf(a.y, ledge.y + 0.9), a.z)
	return game.ray(a, b, 1).is_empty() and game.ray(b, ledge + Vector3.UP * 0.9, 1).is_empty()
func _physics_process(dt: float) -> void:
	if not alive or game.paused: return
	if game.frozen: velocity = Vector3.ZERO; return
	var iv := Vector2(float(act("right")) - float(act("left")), float(act("back")) - float(act("fwd"))).normalized()
	var bas := Basis(Vector3.UP, yaw); var wish := bas * Vector3(iv.x, 0, iv.y)
	var ground := is_on_floor()
	if mantle_t >= 0.0:
		mantle_t += dt / 0.42
		var t := smoothstep(0, 1, mantle_t)
		var p := mantle_a.lerp(mantle_b, smoothstep(0.35, 1, mantle_t)); p.y = lerpf(mantle_a.y, mantle_b.y, smoothstep(0, 0.65, mantle_t))
		global_position = p; velocity = Vector3.ZERO
		if mantle_t >= 1.0: mantle_t = -1.0; velocity = bas * Vector3(0, 0, -2.5)
		return
	if hook != Vector3.INF:
		var v := hook - (global_position + Vector3.UP * 1.2); hook_t += dt
		if just("jump") or v.length() < 1.4 or hook_t > 2.4 or (hook_t > 0.35 and velocity.length() < 2.0):
			velocity = v.normalized() * 6.5 + Vector3.UP * (6.5 if just("jump") else 4.2); hook = Vector3.INF; coyote = 0.0
			if ledge != Vector3.INF and _reach(): mantle_a = global_position; mantle_b = ledge; mantle_t = 0.0; vm.throw_t = 0.25; Lib.play2d(game, "cloth", -4, 0.8)
			else: _try_mantle(bas)
		else:
			velocity = velocity.move_toward(v.normalized() * 19.0, 95.0 * dt); fall_v = 0.0; air_t += dt; was_ground = false; sprint_on = false; move_and_slide(); return
	# Haltung
	if not Settings.toggle_crouch and ground and sliding <= 0.0 and not just("crouch"): crouching = act("crouch") or (crouching and not _can_stand())
	if just("crouch"):
		if ground and sprinting and velocity.length() > 5.2 and sliding <= 0.0:
			sliding = 0.72; slide_dir = Vector3(velocity.x, 0, velocity.z).normalized(); crouching = true
			velocity = slide_dir * 9.6; Lib.play2d(game, "slide", -8)
		else:
			crouching = not crouching; sprint_on = false
	if Settings.toggle_sprint:
		if just("sprint") and not (wd().has("scope") and ads > 0.5): sprint_on = not sprint_on
	else: sprint_on = act("sprint")
	sprinting = sprint_on and iv.y < -0.4 and not want_ads and ground and sliding <= 0.0 and reloading <= 0.0 and throwing <= 0.0 and melee <= 0.0 and not (act("fire") and switching <= 0.0) and cook < 0
	if sprinting and crouching and _can_stand(): crouching = false
	var spd := (SPRINT if sprinting else (CROUCH if crouching else WALK)) * float(wd().move)
	if ads > 0.5: spd *= 0.62
	if jug > 0: spd *= 0.92
	if perk("speed"): spd *= 1.12
	if game.sv: spd *= 1.0 + 0.06 * card("speed")
	if game.mu: spd *= game.mt.speed(self)
	if game.sx.rush > 0.0: spd *= 1.25
	if iv.y > 0: spd *= 0.86
	coyote = 0.1 if ground else coyote - dt
	jump_buf = 0.12 if just("jump") else jump_buf - dt
	if sliding > 0.0:
		sliding -= dt
		var v := slide_dir * lerpf(3.0, 9.6, clampf(sliding / 0.72, 0, 1)) + wish * 0.8
		velocity.x = v.x; velocity.z = v.z
		if sliding <= 0.0: sliding = 0.0
	else:
		var hv := Vector2(velocity.x, velocity.z); var tv := Vector2(wish.x, wish.z) * spd
		# Zügig anlaufen, dann weich in den Sprint ziehen; Richtungswechsel greifen etwas härter.
		var acc := 11.0
		if ground:
			acc = 36.0
			if iv == Vector2.ZERO: acc = 30.0
			elif hv.dot(tv) < 0.0: acc = 52.0
			elif hv.length() > WALK * 0.92 and tv.length() > hv.length(): acc = 13.0
		var h := hv.move_toward(tv, acc * dt)
		velocity.x = h.x; velocity.z = h.y
	if jump_buf > 0.0:
		if _try_mantle(bas): jump_buf = 0.0; return
		if coyote > 0.0 and _can_stand():
			velocity.y = 4.9; coyote = 0; jump_buf = 0; sliding = 0; crouching = false; Lib.play2d(game, "cloth", -10); vm.land_v += 0.7
	if not ground:
		velocity.y -= (5.6 if game.mu.has("mond") else 13.5) * dt; fall_v = velocity.y; air_t += dt
		if act("jump") and air_t > 0.12 and iv.y < 0 and _try_mantle(bas): return
	elif not was_ground:
		var f := clampf(-fall_v / 9.0, 0, 1.6)
		vm.land_v -= f * 2.2; shake = maxf(shake, f * 0.12); Lib.play2d(game, "step_%d" % (randi() % 10), -8 + f * 5)
		if fall_v < -13.0 and not soft: hurt((-fall_v - 13.0) * 9.0, null, "fall", Vector3.UP, "Sturz", global_position)
		air_t = 0; fall_v = 0; soft = false
	was_ground = ground
	# Kapselhöhe
	var th := 1.8
	if crouching: th = 1.15
	if th > cap.height and not _can_stand(): th = cap.height; crouching = true
	cap.height = move_toward(cap.height, th, dt * 5.5); shape.position.y = cap.height * 0.5
	move_and_slide()
	# Schritte
	var hs := Vector2(velocity.x, velocity.z).length()
	if ground and sliding <= 0.0 and hs > 1.0:
		step_acc += hs * dt
		if step_acc > (2.55 if sprinting else 1.95):
			step_acc = 0; Lib.play2d(game, "step_%d" % (randi() % 10), -13 if sprinting else (-26 if crouching else -18), randf_range(0.9, 1.08))

func _can_stand() -> bool:
	var q := PhysicsShapeQueryParameters3D.new(); var c := SphereShape3D.new(); c.radius = 0.3; q.shape = c; q.collision_mask = 1; q.transform = Transform3D(Basis(), global_position + Vector3.UP * 1.48)
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()

func _try_mantle(bas: Basis) -> bool:
	var sp := get_world_3d().direct_space_state; var f := bas * Vector3(0, 0, -1)
	var hitw := false
	for y in [0.5, 1.0]:
		if sp.intersect_ray(PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * y, global_position + Vector3.UP * y + f * 0.95, 1)): hitw = true
	if not hitw: return false
	for d in [0.75, 1.0]:
		var top = global_position + f * d + Vector3.UP * 2.35
		if sp.intersect_ray(PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 1.6, top, 1)): continue
		var r := sp.intersect_ray(PhysicsRayQueryParameters3D.create(top, top + Vector3.DOWN * 2.0, 1))
		if r and r.normal.y > 0.8:
			var h: float = r.position.y - global_position.y
			if h < 0.55 or h > 1.95: continue
			var q := PhysicsShapeQueryParameters3D.new(); var c := CapsuleShape3D.new(); c.radius = 0.28; c.height = 1.1; q.shape = c; q.collision_mask = 1; q.transform = Transform3D(Basis(), r.position + Vector3.UP * 0.62)
			if not sp.intersect_shape(q, 1).is_empty(): continue
			mantle_a = global_position; mantle_b = r.position + Vector3.UP * 0.03; mantle_t = 0.0
			q.transform.origin = r.position + Vector3.UP * 1.3
			if not sp.intersect_shape(q, 1).is_empty(): crouching = true; cap.height = 1.15
			vm.throw_t = 0.25; Lib.play2d(game, "cloth", -4, 0.8)
			return true
	return false

func _process(dt: float) -> void:
	if not game or game.paused: return
	if not alive:
		_death_cam(dt); return
	var w := wd(); var g := gun(); var t := now()
	# Regeneration
	if hp < max_hp and t - last_hurt > 4.2 - card("reg") and jug <= 0.0 and not game.mu.has("vampir"): hp = minf(max_hp, hp + dt * 38.0)
	if jug > 0.0:
		jug -= dt
		if jug <= 0.0: max_hp = base_hp(); hp = minf(hp, max_hp)
	cool -= dt; melee -= dt
	var busy = throwing > 0.0 or melee > 0.0 or switching > 0.0 or mantle_t >= 0.0 or game.frozen
	want_ads = (act("ads") if not Settings.toggle_ads else (not want_ads if just("ads") else want_ads)) and not busy and cook < 0 and (reloading <= 0.0 or w.has("shells"))
	var ads_can = want_ads and not (w.mode == "bolt" and cool > 0.12 and cool < 60.0 / w.rpm - 0.22)
	ads = move_toward(ads, 1.0 if ads_can else 0.0, dt / float(w.ads))
	# Waffenwechsel
	if switching > 0.0:
		switching -= dt
		if switch_to >= 0 and switching < 0.2:
			cur = switch_to; switch_to = -1; vm.setup(gun().id, gun().camo, gun().att); shots = 0
	elif not busy:
		for i in 2:
			if just("w%d" % (i + 1)) and i != cur: _switch(i)
		if just("wnext"): _switch(1 - cur)
	# Nachladen
	if reloading > 0.0:
		reloading -= dt
		if reloading <= 0.0: _reload_done()
	elif not busy and cook < 0 and g.res > 0 and ((just("reload") and g.mag < w.mag) or (g.mag == 0 and Settings.auto_reload and cool <= -0.05 and not act("fire"))): _reload()
	# Feuern
	var trig = act("fire") and not game.frozen
	if burst > 0 and (busy or reloading > 0.0 or g.mag <= 0): burst = 0
	if burst > 0 and cool <= 0.0: burst -= 1; _fire(w, g); semi_lock = true; if burst == 0: cool = w.gap
	if not trig:
		semi_lock = false
		if t - last_shot > 0.25: shots = 0
	if trig and not busy and cook < 0 and mantle_t < 0 and vm.equip_t > 0.75 and vm.sprint < 0.35 and cool <= 0.0:
		if reloading > 0.0 and w.has("shells") and g.mag > 0: reloading = 0; vm.cancel_reload()
		if reloading <= 0.0:
			if g.mag > 0 and (w.mode == "auto" or not semi_lock):
				_fire(w, g)
				if w.mode == "burst": burst = w.burst - 1
			elif g.mag == 0 and not semi_lock: Lib.play2d(game, "dry", -8); cool = 0.2
			semi_lock = true
	# Granaten
	if cook >= 0.0:
		cook -= dt
		if not act(("frag" if throw_kind == "frag" else "smoke")) or cook <= 0.05: _throw()
	elif throwing > 0.0: throwing -= dt
	elif not busy:
		if just("frag") and frags > 0: _prime("frag")
		elif just("smoke") and smokes > 0: _prime("smoke")
		elif just("melee"): _melee()
		elif just("inspect") and reloading <= 0.0: vm.inspect_t = 0.0
	if just("use") and now() - spawn_t > 0.3:
		if game.sv and Engine.get_process_frames() - game.sv.closed < 4: pass
		elif game.sv and game.sv.near_station(): game.shop.emit()
		else: game.pickup(self)
	for i in 5:
		if just("ks%d" % (i + 1)): game.use_streak(self, i)
	if just("mark"): _mark()
	_camera(dt, w)

var throw_kind := "frag"
var burst := 0
func _prime(k: String) -> void:
	throw_kind = k; cook = 3.0 if k == "frag" else 2.0; reloading = 0; vm.cancel_reload(); vm.throw_t = 0.0; Lib.play2d(game, "pin", -8)
func _throw() -> void:
	var f := cook; cook = -1.0; throwing = 0.42; vm.throw_t = 0.42; Lib.play2d(game, "swing", -6)
	if throw_kind == "frag": frags -= 1
	else: smokes -= 1
	var d := -cam.global_basis.z
	Grenade.throw(game, self, throw_kind, cam.global_position + d * 0.45 - cam.global_basis.x * 0.12, d * 17.5 + Vector3.UP * 2.6 + velocity * 0.4, maxf(f, 0.02) if throw_kind == "frag" else 1.6)

func _melee() -> void:
	melee = 0.62; vm.melee_t = 0.0; reloading = 0; vm.cancel_reload(); Lib.play2d(game, "swing", -3)
	get_tree().create_timer(0.14).timeout.connect(func():
		if not alive: return
		var best: Soldier = null; var bd := 2.7
		for s: Soldier in game.soldiers:
			if s.team == team or not s.alive: continue
			var v := s.chest() - cam.global_position
			if v.length() < bd and v.normalized().dot(-cam.global_basis.z) > 0.6 and game.los(cam.global_position, s.chest()): best = s; bd = v.length()
		if best:
			game.fx.impact("flesh", best.chest() + Vector3.UP * 0.1, (cam.global_position - best.chest()).normalized()); shake = 0.25
			var k: bool = game.deal(best, 135, self, "chest", -cam.global_basis.z, "Kampfmesser", best.chest()); game.hud.hit(k, false)
			if best.global_position.distance_to(global_position) > 1.2: velocity += -cam.global_basis.z * 4.0
		else:
			var r = game.ray(cam.global_position, cam.global_position - cam.global_basis.z * 1.8, 1)
			if r: game.fx.impact(game.surface(r), r.position, r.normal))

func _switch(i: int) -> void:
	if i >= guns.size(): return
	if i == cur and switch_to < 0: return
	switching = 0.34; swap_t = now(); switch_to = i; reloading = 0; vm.cancel_reload(); cook = -1; Lib.play2d(game, "cloth", -6)

func _reload() -> void:
	var w := wd(); reload_full = w.reload * (0.67 if perk("fast") else 1.0) * pow(0.88, card("fast")) * (1.0 if gun().mag > 0 or w.has("shells") else 1.18); reloading = reload_full
	vm.reload(reload_full, gun().mag == 0)
	if w.has("shells"): get_tree().create_timer(reload_full * 0.42).timeout.connect(func(): if reloading > 0: Lib.play2d(game, "shell_in", -5))
	else:
		for q in [[0.20, "mag_out"], [0.55, "mag_in"], [0.80, "bolt"]]:
			if q[1] == "bolt" and gun().mag > 0: continue
			var c := cur
			get_tree().create_timer(reload_full * q[0]).timeout.connect(func(): if reloading > 0 and cur == c: Lib.play2d(game, q[1], -4))

func _reload_done() -> void:
	reloading = 0; var g := gun(); var w := wd()
	if w.has("shells"):
		g.mag += 1; g.res -= 1
		if g.mag < w.mag and g.res > 0 and not act("fire"): _reload()
		else: Lib.play2d(game, "pump" if not w.has("revolver") else "bolt", -5)
	else:
		var n: int = mini(w.mag - g.mag, g.res); g.mag += n; g.res -= n
	shots = 0

func _fire(w: Dictionary, g: Dictionary) -> void:
	if (jug <= 0.0 or randf() < 0.5) and not game.mu.has("inf") and not (game.sv and randf() < 0.125 * card("frei")): g.mag -= 1
	cool = 60.0 / w.rpm; last_shot = now(); shots += 1
	if g.get("lvl", 0) > 0: w = w.duplicate(); w.dmg *= 1.0 + 0.25 * g.lvl; w.dmin *= 1.0 + 0.25 * g.lvl
	if game.sv and (card("dmg") or card("head")): w = w.duplicate(); w.dmg *= 1.0 + 0.12 * card("dmg"); w.dmin *= 1.0 + 0.12 * card("dmg"); w.head *= 1.0 + 0.25 * card("head")
	var a := smoothstep(0, 1, ads)
	var mv := Vector2(velocity.x, velocity.z).length()
	var sp: float = w.hip * (1.0 + mv * 0.09 + (0.9 if not is_on_floor() else 0.0) + spread) * (0.72 if crouching else 1.0)
	sp = lerpf(sp, 0.03 + spread * 0.12 + (1.2 if not is_on_floor() else 0.0), a)
	if w.has("pellets"): sp = lerpf(w.hip, w.hip * 0.72, a)
	spread = minf(spread + 0.16, 1.3)
	var d := -cam.global_basis.z; var o := cam.global_position
	var mz := vm.muzzle_world(cam)
	var any := 0; var killed := false; var headshot := false
	if w.has("nade"): Grenade.throw(game, self, "gl", o + d * 0.5, d * 46.0 + cam.global_basis.y * 1.6 + velocity * 0.3, 5.0)
	for i in w.get("pellets", 1) if not w.has("nade") else 0:
		var r := sqrt(randf()) * deg_to_rad(sp); var an := randf() * TAU
		var dd := (d + cam.global_basis.x * cos(an) * r + cam.global_basis.y * sin(an) * r).normalized()
		var res = game.shoot(self, o, dd, w, g.id, mz, (i == 0 and w.mode != "bolt") or i % 3 == 0)
		if res > 0: any = maxi(any, res)
		if res & 2: headshot = true
		if res & 4: killed = true
	if any > 0:
		game.hud.hit(killed, headshot)
		Lib.play2d(game, "imp_flesh_%d" % (randi() % 4), -10.0 if not killed else -5.0, randf_range(1.05, 1.2))
	vm.fire(ads); game.fx.emit("mz", mz, d, 0.8)
	fired += 1; if any > 0: landed += 1
	if w.has("supp"): Lib.play2d(game, "fire_%s_%d" % [w.snd, randi() % 3], -5.0, randf_range(1.22, 1.3), "Quiet")
	else: Lib.play2d(game, "fire_%s_%d" % [w.snd, randi() % 3], -3.0 if w.snd != "heavy" else -1.0, randf_range(0.97, 1.03), "Guns")
	game.heard(self, 60 if not w.has("supp") else 14, w.has("supp"))
	# Rückstoß: erst ruhig, dann seitlich wandernd
	var pat := sin(shots * 0.55 + (3.0 if w.file.ends_with("East") else 0.0))
	var rk := Vector2((randf_range(-0.6, 0.6) + pat * 0.8) * w.rec[1], w.rec[0] * (1.25 if shots == 1 else clampf(1.05 - shots * 0.012, 0.7, 1.0))) * lerpf(1.0, 0.82, a) * (0.85 if crouching else 1.0)
	kick_v += rk * 15.0
	shake = maxf(shake, 0.015 + w.rec[0] * 0.016); fov_k = minf(fov_k + 0.35 + w.rec[0] * 0.45, 2.6)
	if w.mode == "pump": get_tree().create_timer(0.2).timeout.connect(func(): Lib.play2d(game, "pump", -6); _eject(w))
	elif w.mode == "bolt": get_tree().create_timer(0.36).timeout.connect(func(): Lib.play2d(game, "bolt", -5); _eject(w))
	else: _eject(w)

func _eject(w: Dictionary) -> void:
	if not alive: return
	var p := cam.global_transform * Vector3(0.10 * (1 - ads) + 0.03, -0.07, -0.30)
	game.fx.shell(p, cam.global_basis * Vector3(randf_range(1.6, 2.6), randf_range(1.2, 2.0), randf_range(-0.2, 0.6)) + velocity, w.has("pellets"))

func _camera(dt: float, w: Dictionary) -> void:
	spread = move_toward(spread, 0, dt * 2.2); fov_k *= exp(-dt * 13.0)
	# Rückstoßfeder: Kamera folgt dem Kick und kehrt teilweise zurück
	kick_v = kick_v.lerp(Vector2.ZERO, 1.0 - exp(-dt * 16.0))
	var dk := kick_v * dt; kick += dk; yaw -= deg_to_rad(dk.x); pitch = clampf(pitch + deg_to_rad(dk.y), -1.5, 1.5)
	if now() - last_shot > 0.11:
		var back := kick * (1.0 - exp(-dt * 7.0)); kick -= back; pitch -= deg_to_rad(back.y * 0.75); yaw += deg_to_rad(back.x * 0.5)
	height = lerpf(height, cap.height, 1.0 - exp(-dt * 16.0))
	var p := get_global_transform_interpolated().origin + Vector3.UP * (height - 0.16)
	var mv := Vector2(velocity.x, velocity.z).length(); var a := smoothstep(0, 1, ads)
	var bk := clampf(mv / 5.0, 0, 1.4) * (1.0 if is_on_floor() and sliding <= 0 else 0.0) * lerpf(1.0, 0.25, a)
	var ph := vm.bob
	p += Vector3.UP * (-cos(ph) * cos(ph) * 0.036 * bk + vm.land * 0.35) + Basis(Vector3.UP, yaw).x * sin(ph) * 0.014 * bk
	var sway := Vector2.ZERO
	if w.has("scope") and ads > 0.8:
		holding = act("sprint") and breath > 0.0
		breath = clampf(breath + (-dt * 0.28 if holding else dt * 0.22), 0, 1)
		var k := 0.05 if holding else (0.30 if not crouching else 0.2)
		sway = Vector2(sin(now() * 0.9) + 0.4 * sin(now() * 2.1), cos(now() * 0.7) * 0.8 + 0.3 * sin(now() * 1.7)) * k
	else: breath = minf(1, breath + dt * 0.3); holding = false
	shake = move_toward(shake, 0, dt * 1.8 * maxf(shake, 0.12))
	var s2: float = (shake * shake * 7.0 + shake * 0.35) * Settings.shake; var n := now() * 34.0
	var strafe := (velocity.dot(Basis(Vector3.UP, yaw).x)) / 5.0
	cam_roll = lerpf(cam_roll, -strafe * 0.9 * (1 - a) + (4.5 if sliding > 0 else 0.0), 1.0 - exp(-dt * 9.0))
	head.global_position = p
	head.global_basis = Basis.from_euler(Vector3(pitch + deg_to_rad(sway.y + sin(n * 1.1) * s2 * 1.2 + sin(ph * 2.0) * 0.12 * bk), yaw + deg_to_rad(sway.x + sin(n * 0.9 + 2.0) * s2), deg_to_rad(cam_roll + sin(n) * s2 * 1.4 + sin(ph) * 0.22 * bk)))
	var fov := Settings.vfov() + (6.0 * smoothstep(0.0, 1.0, vm.sprint)) - fov_k * lerpf(1.0, 0.5, a) + (6.0 if sliding > 0 else 0.0)
	var zf := rad_to_deg(2.0 * atan(tan(deg_to_rad(Settings.vfov()) * 0.5) / float(w.zoom)))
	var target := lerpf(fov, zf, a) if not w.has("scope") else lerpf(fov, zf, smoothstep(0.72, 1.0, ads))
	cam.fov = lerpf(cam.fov, target, 1.0 - exp(-dt * 26.0))
	vm.visible = not (w.has("scope") and ads > 0.9)
	vm.update(dt, {look = look_v / maxf(dt * 60.0, 0.3), ads = ads, sprint = 1.0 if sprinting and mv > 4.2 else 0.0, crouch = 1.0 if crouching else 0.0, slide = 1.0 if sliding > 0 else 0.0, speed = mv, ground = is_on_floor(), strafe = clampf(strafe, -1, 1), vel = cam.global_basis.inverse() * velocity, stow = 1.0 if switching > 0.0 and switch_to >= 0 else 0.0, trigger = act("fire"), empty = gun().mag == 0})
	look_v = Vector2.ZERO
	if just("light") and w.has("light"): lamp_on = not lamp_on; Lib.play2d(game, "dry", -14, 1.6)
	lamp.visible = lamp_on and w.has("light") and vm.visible
	var ray := {}
	if w.has("laser") and ads < 0.75 and vm.sprint < 0.4 and reloading <= 0.0 and switching <= 0.0:
		ray = game.ray(cam.global_position, cam.global_position - cam.global_basis.z * 90.0, 1)
		for b in game.bots:
			if not b.alive or b.team == team: continue
			var h: Dictionary = b.hit_ray(cam.global_position, -cam.global_basis.z, cam.global_position.distance_to(ray.position) if ray else 90.0)
			if h: ray = {position = h.pos, normal = cam.global_basis.z}
	dot.visible = not ray.is_empty()
	if ray: dot.global_position = ray.position + ray.normal * 0.004; dot.global_basis = Basis().scaled(Vector3.ONE * clampf(cam.global_position.distance_to(ray.position) * 0.0045, 0.008, 0.16))
	game.hud.scope((ads - 0.88) / 0.12 if w.has("scope") else 0.0)

func hurt(dmg: float, from: Soldier, part: String, dir: Vector3, weapon: String, _pos: Vector3) -> bool:
	if not alive or now() - spawn_t < 1.6: return false
	if from is Bot and not from.human: dmg *= game.bot_dmg()
	if armor > 0.0: var ab := minf(armor, dmg * 0.8); armor -= ab; dmg -= ab
	hp -= dmg; last_hurt = now(); shake = maxf(shake, clampf(dmg / 90.0, 0.08, 0.5))
	if vm: vm.rr_v += Vector3(randf_range(-2, 2), randf_range(-2, 2), randf_range(-4, 4))
	game.hud.damaged(dmg, dir)
	Lib.play2d(game, "imp_flesh_%d" % (randi() % 4), -4)
	if hp <= 0.0 and perk("revive"):
		game.sv.perks.erase("revive"); hp = max_hp; spawn_t = now() + 1.0; game.hud.banner("ZWEITE CHANCE", "Du bist wieder auf den Beinen", 2.2); Lib.play2d(game, "streak", -4, 1.2); return false
	if hp <= 0.0:
		hit_dir = dir; hit_dmg = dmg; hit_pos = _pos
		alive = false; hp = 0; vm.visible = false; lamp.visible = false; dot.visible = false; ads = 0; game.hud.scope(0); shape.disabled = true
		killer = from; death_cam = cam.global_position
		Lib.play2d(game, "death_%d" % (randi() % 11), -4)
		game.drop_gun(gun().id, gun().camo, chest(), gun().att); game.died(self, from, weapon, part == "head")
		return true
	return false

func _death_cam(dt: float) -> void:
	death_cam.y = move_toward(death_cam.y, global_position.y + 0.45, dt * 2.6)
	head.global_position = death_cam
	var tgt := head.global_basis
	if killer and killer != self and is_instance_valid(killer): tgt = Basis.looking_at(killer.chest() - death_cam + Vector3(0.001, 0, 0))
	head.global_basis = head.global_basis.orthonormalized().slerp((tgt * Basis(Vector3.BACK, 0.35)).orthonormalized(), 1.0 - exp(-dt * 3.0))
	cam.fov = lerpf(cam.fov, 58, 1.0 - exp(-dt * 3.0))

## Mittlere Maustaste: Gegner im Blick oder den anvisierten Ort markieren
func _mark() -> void:
	var o := cam.global_position; var f := look(); var best: Soldier = null; var ba := 0.09
	for s in game.soldiers:
		if s.team != team and s.alive and s is Bot and not (s as Bot).calm and s.visible_from_player():
			var a := f.angle_to(s.chest() - o); if a < ba: ba = a; best = s
	if best:
		game.hud.pin(best, Vector3.ZERO)
		if game.master: for b in game.bots: if b.team == team and b.alive and b.target == null: b.last_known = best.global_position; b.goal = Vector3.ZERO
		return
	var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(o, o + f * 120.0, 1)); if r: game.hud.pin(null, r.position)
func add_shake(a: float) -> void: shake = minf(1.0, maxf(shake, a))
