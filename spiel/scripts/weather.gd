extends Node3D
## Unwetter: Gewitter am Hafen, Sandsturm in der Stadt, Schneesturm im Frostlager. Dazu Sonnenstrahlen und Tropfen für den Bildeffekt.

var w: Node3D
var kind := 0            # 0 Regen, 1 Sand, 2 Schnee
var bolt := 6.0
var flash := 0.0
var gust := 0.0
var t := 0.0
var fx: GPUParticles3D
var snd: AudioStreamPlayer
var base := {}

func setup(world: Node3D, map: int) -> void:
	w = world; kind = clampi(map, 0, 2); var e: Environment = w.env; var k: Dictionary = w.dark if w.is_night else w.day
	w.sun.light_energy = k.sun * [0.10, 0.30, 0.14][kind]; w.sun.light_color = [Color(0.72, 0.80, 0.95), Color(1.0, 0.62, 0.30), Color(0.80, 0.88, 1.0)][kind]
	var n := 0.35 if w.is_night else 1.0; e.fog_sky_affect = [0.55, 1.0, 0.95][kind]; e.fog_density = [0.010, 0.030, 0.030][kind]
	e.fog_light_color = [Color(0.20, 0.23, 0.27), Color(0.52, 0.33, 0.17), Color(0.50, 0.56, 0.64)][kind] * n; e.fog_light_color.a = 1.0; e.volumetric_fog_density = [0.012, 0.022, 0.020][kind]
	e.adjustment_saturation = k.sat * [0.86, 1.0, 0.85][kind]; (e.sky.sky_material as PanoramaSkyMaterial).energy_multiplier = k.sky * [0.42, 0.6, 0.6][kind]
	if kind == 0:
		if w.rain == null: w._make_rain()
		w.rain.visible = true; w.rain.emitting = true; w.wet_rain(1.0)
	else: _storm()
	base = {sun = w.sun.light_energy, col = w.sun.light_color, amb = e.ambient_light_energy, fog = e.fog_density}
	snd = AudioStreamPlayer.new(); var s: AudioStreamWAV = (load("res://assets/wetter/rain.wav" if kind == 0 else "res://assets/wetter/wind.wav") as AudioStreamWAV).duplicate(); s.loop_mode = AudioStreamWAV.LOOP_FORWARD; s.loop_end = int(s.get_length() * s.mix_rate); snd.stream = s; snd.volume_db = -16 if kind == 0 else -13; snd.bus = "SFX"; add_child(snd); snd.play()
	for p in w.probes: p.update_mode = ReflectionProbe.UPDATE_ALWAYS; p.set_deferred("update_mode", ReflectionProbe.UPDATE_ONCE)

func stop() -> void:
	if w and is_instance_valid(w): w.env.fog_sky_affect = 0.0; w.wet_rain(0.0); w.set_time(w.is_night)
	queue_free()

func _storm() -> void:
	fx = GPUParticles3D.new(); fx.amount = 2600; fx.lifetime = 2.2; fx.preprocess = 2.2; fx.local_coords = false; fx.visibility_aabb = AABB(Vector3(-30, -14, -30), Vector3(60, 28, 60)); fx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; fx.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
	var m := ParticleProcessMaterial.new(); m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; m.emission_box_extents = Vector3(17, 5, 17); m.direction = Vector3(1, -0.12, 0.3); m.spread = 7; m.initial_velocity_min = 9; m.initial_velocity_max = 15; m.gravity = Vector3(0, -0.4, 0); m.turbulence_enabled = true; m.turbulence_noise_strength = 1.6; m.turbulence_noise_scale = 4.0; m.turbulence_influence_min = 0.03; m.turbulence_influence_max = 0.10; m.scale_min = 0.5; m.scale_max = 1.6
	var q := QuadMesh.new(); q.size = Vector2(0.014, 0.16) if kind == 2 else Vector2(0.008, 0.20); var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mt.albedo_color = (Color(0.80, 0.86, 0.94, 0.55) if kind == 2 else Color(0.62, 0.42, 0.24, 0.45)) * (Color(0.4, 0.4, 0.45, 1) if w.is_night else Color.WHITE)
	mt.cull_mode = BaseMaterial3D.CULL_DISABLED; mt.proximity_fade_enabled = true; mt.proximity_fade_distance = 0.3; mt.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA; mt.distance_fade_min_distance = 0.4; mt.distance_fade_max_distance = 1.6
	q.material = mt; fx.process_material = m; fx.draw_pass_1 = q; add_child(fx)

func _process(dt: float) -> void:
	if w == null or base.is_empty(): return
	t += dt; var c := get_viewport().get_camera_3d(); var e: Environment = w.env
	if fx and c: fx.global_position = c.global_position + Vector3(-7, 1.5, -2) - c.global_basis.z * Vector3(5, 0, 5)
	gust = 0.5 + 0.5 * sin(t * 0.37) * sin(t * 0.23 + 1.0)
	e.fog_density = base.fog * (0.75 + gust * (0.7 if kind else 0.25)); if snd: snd.pitch_scale = 0.94 + gust * 0.12
	if kind != 0: return
	bolt -= dt; flash = move_toward(flash, 0.0, dt * 3.4)
	if bolt <= 0.0:
		bolt = randf_range(7.0, 18.0); flash = 1.0; var near := randf_range(0.4, 2.6)
		get_tree().create_timer(near, false).timeout.connect(func(): if is_inside_tree(): Lib.play2d(self, "explosion_far", -2.0 - near * 3.0, randf_range(0.34, 0.5)))
	var f := flash * (0.55 + 0.45 * sin(t * 70.0)) if flash > 0.0 else 0.0
	w.sun.light_energy = base.sun + f * 5.0; w.sun.light_color = base.col.lerp(Color(0.78, 0.86, 1.0), minf(f * 2.0, 1.0)); e.ambient_light_energy = base.amb * (1.0 + f * 2.2)

# ---------------------------------------------------------------- Bildeffekte
static var _occ := 0.0
static var _dry := 0.0
## Sonnenstand auf dem Bildschirm und Regen auf der Linse
static func lens(post: ShaderMaterial, c: Camera3D, w: Node3D, dt: float) -> void:
	if post == null or c == null or w == null or not is_instance_valid(w): return
	var d: Vector3 = w.sun.global_basis.z; var at := c.global_position + d * 400.0; var sp := c.get_world_3d().direct_space_state; var k := 0.0; var uv := Vector2(0.5, 0.5)
	if Settings.rays and not w.is_night and Settings.quality >= 1 and not c.is_position_behind(at):
		var vs := c.get_viewport().get_visible_rect().size; uv = c.unproject_position(at) / vs; var o := maxf(absf(uv.x - 0.5), absf(uv.y - 0.5)); k = 1.0 - smoothstep(0.55, 1.0, o); k *= clampf(w.sun.light_energy / 2.5, 0.0, 1.0)
	var vis := 0.0
	if k > 0.0 and sp:
		for s in [Vector3.ZERO, c.global_basis.x * 7.0, c.global_basis.x * -7.0]: if sp.intersect_ray(PhysicsRayQueryParameters3D.create(c.global_position, at + s, 1)).is_empty(): vis += 0.34
	_occ = lerpf(_occ, vis, 1.0 - exp(-dt * 9.0)); post.set_shader_parameter("sun_uv", uv); post.set_shader_parameter("sun_k", k); post.set_shader_parameter("sun_vis", _occ); post.set_shader_parameter("sun_col", w.sun.light_color)
	var wet := 0.0
	if Settings.rays and w.rain and w.rain.visible and w.raining and sp and sp.intersect_ray(PhysicsRayQueryParameters3D.create(c.global_position, c.global_position + Vector3.UP * 24.0, 1)).is_empty(): wet = clampf(0.55 + c.global_basis.z.y * -0.9, 0.25, 1.0)
	_dry = move_toward(_dry, wet, dt * (0.6 if wet > _dry else 0.25)); post.set_shader_parameter("drops", _dry)
