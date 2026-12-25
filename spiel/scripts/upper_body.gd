class_name UpperBody
extends SkeletonModifier3D
## Legt nach der Laufanimation Zielhaltung, Waffe und Arme über das Skelett.
var bot: Bot
var ik: ArmIK
var gun: Node3D
var w: Dictionary
var trig := Vector3.ZERO
var lh := {}
const S := 1.1

func _process_modification_with_delta(dt: float) -> void:
	if bot == null or gun == null or not bot.alive: return
	apply(dt)

func apply(dt: float) -> void:
	var sk := get_skeleton()
	if ik == null: ik = ArmIK.new(sk)
	var inv := sk.global_basis.orthonormalized().inverse()
	var d: Vector3 = inv * bot.aim_dir
	var yaw := clampf(atan2(d.x, d.z), -1.9, 1.9); var pit := asin(clampf(d.y, -1, 1))
	# Wirbelsäule verdrehen
	for q in [["Spine", 0.25], ["Spine1", 0.35], ["Spine2", 0.4]]:
		var i: int = ik.b[q[0]]; var g := sk.get_bone_global_pose(i)
		var f = bot.fl * q[1]; var fb := Basis(f.normalized(), f.length()) if f.length() > 0.001 else Basis()
		g.basis = fb * Basis(Vector3.UP, yaw * q[1]) * Basis(Vector3.RIGHT, (-pit * 0.75 + 0.10) * q[1]) * g.basis
		sk.set_bone_global_pose(i, g)
	var lower := bot.lower_w
	var ab := Basis.looking_at(d, Vector3.UP)
	ab = ab * Basis(Vector3.UP, 0.55 * lower) * Basis(Vector3.RIGHT, -0.55 * lower)
	var sr := sk.get_bone_global_pose(ik.b["R_UpperArm"]).origin; var sl := sk.get_bone_global_pose(ik.b["L_UpperArm"]).origin
	var pistol: bool = w.has("pistol")
	var hold := Vector3(-0.13, 0.055, -0.27) if not pistol else Vector3(-0.17, 0.10, -0.47)
	hold = hold.lerp(Vector3(-0.12, -0.16, -0.25), lower)
	bot.gun_kick = lerpf(bot.gun_kick, 0, 1.0 - exp(-dt * 18.0))
	hold.z += bot.gun_kick * 0.05
	if bot.reload_a > 0: ab = ab * Basis(Vector3.BACK, 0.3 * bot.reload_a) * Basis(Vector3.RIGHT, 0.25 * bot.reload_a)
	var gp := sr + ab * (hold - trig * S)
	gun.global_transform = sk.global_transform * Transform3D(ab.scaled(Vector3.ONE * S), gp)
	# Kopf
	var hb: int = ik.b["Head"]; var hg := sk.get_bone_global_pose(hb)
	hg.basis = Basis.looking_at(-d, Vector3.UP) * ik.rest["Head"].basis; sk.set_bone_global_pose(hb, hg)
	if bot.game.mu.has("kopf") and bot.team != bot.game.player.team: sk.set_bone_pose_scale(hb, Vector3.ONE * 2.1)
	var rp := trig + Vector3(0.020, -0.052, 0.112)
	ik.solve("R", sr, gp + ab * (rp * S), ab * Vector3(-0.10, 0.04, -1.0), ab * Vector3(0.10, 1.0, 0.22), Vector3(-0.55, -1.0, -0.15))
	ik.fingers("R", [45, 104, 108, 104], [34, -8])
	var hp: Vector3 = lh.P - lh.f.normalized() * 0.082 - lh.n.normalized() * 0.026
	if bot.reload_a > 0: hp = hp.lerp(trig + Vector3(-0.05, -0.16, -0.05), bot.reload_a)
	ik.solve("L", sl, gp + ab * (hp * S), ab * lh.f, ab * lh.a, Vector3(0.7, -0.9, 0.1))
	ik.fingers("L", lh.c, lh.t)
	bot.store_zones()
