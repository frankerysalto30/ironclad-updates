class_name ArmIK
## Zwei-Knochen-IK und Fingerposen für das Biped-Skelett (Arme in Ego- und Außenansicht).
var sk: Skeleton3D
var b := {}
var rest := {}
var hand_frame := {}

func _init(s: Skeleton3D) -> void:
	sk = s
	for i in sk.get_bone_count():
		var n := sk.get_bone_name(i).replace("Bip01_", "").replace("Bip01 ", "").replace(" ", "_")
		b[n] = i
		rest[n] = sk.get_bone_global_rest(i)
	for side in ["L", "R"]:
		var h: Transform3D = rest[side + "_Hand"]
		var f: Vector3 = (rest[side + "_Finger2"].origin - h.origin).normalized()
		var a: Vector3 = rest[side + "_Finger1"].origin - rest[side + "_Finger4"].origin
		hand_frame[side] = frame(f, a)

## Basis aus Fingerrichtung f und Daumenseite a
static func frame(f: Vector3, a: Vector3) -> Basis:
	var z := f.normalized()
	var x := a.cross(z).normalized()
	return Basis(x, z.cross(x), z)

func _aim(n: String, child: String, from: Vector3, to: Vector3, pole_rest: Vector3, pole: Vector3) -> Transform3D:
	var d0: Vector3 = (rest[child].origin - rest[n].origin).normalized()
	var r0 := frame(d0, pole_rest)
	var r1 := frame((to - from).normalized(), pole)
	return Transform3D(r1 * r0.inverse() * rest[n].basis, from)

## hand: Ziel im Skelettraum, f/a: Fingerrichtung und Daumenseite, pole: Ellenbogenrichtung
func solve(side: String, shoulder: Vector3, hand: Vector3, f: Vector3, a: Vector3, pole: Vector3) -> void:
	var U := side + "_UpperArm"; var F := side + "_Forearm"; var H := side + "_Hand"
	var l1: float = rest[U].origin.distance_to(rest[F].origin)
	var l2: float = rest[F].origin.distance_to(rest[H].origin)
	var v := hand - shoulder
	var d := v.length()
	if d > (l1 + l2) * 0.995:
		shoulder = hand - v / d * (l1 + l2) * 0.995
		d = (l1 + l2) * 0.995
		v = hand - shoulder
	d = maxf(d, 0.05)
	var dir := v / d
	var ca := clampf((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1, 1)
	var pp := (pole - dir * pole.dot(dir)).normalized()
	var elbow := shoulder + dir * (l1 * ca) + pp * (l1 * sqrt(1.0 - ca * ca))
	var pr: Vector3 = Vector3(0, 0, -1)
	var ub: Vector3 = rest[F].origin - (rest[U].origin + rest[H].origin) * 0.5
	if ub.length() > 0.02: pr = ub.normalized()
	sk.set_bone_global_pose(b[U], _aim(U, F, shoulder, elbow, pr, pp))
	# Unterarm folgt halb der Handdrehung
	var fa := _aim(F, H, elbow, hand, pr, pp)
	var hb: Basis = frame(f, a) * hand_frame[side].inverse() * rest[H].basis
	var ax := (hand - elbow).normalized()
	var ref: Basis = hb * (rest[F].basis.inverse() * rest[H].basis).inverse()
	var q := (ref * fa.basis.inverse()).get_rotation_quaternion()
	var tw := 2.0 * atan2(Vector3(q.x, q.y, q.z).dot(ax), q.w)
	tw = wrapf(tw, -PI, PI)
	fa.basis = Basis(ax, clampf(tw, -1.6, 1.6) * 0.6) * fa.basis
	sk.set_bone_global_pose(b[F], fa)
	sk.set_bone_global_pose(b[H], Transform3D(hb, hand))

## curl: 4 Finger (Zeige..klein) je Gesamtkrümmung in Grad, thumb: [beugen, anlegen]
func fingers(side: String, curl: Array, thumb: Array) -> void:
	var hf: Basis = hand_frame[side]
	var sgn := 1.0
	var axis_m: Vector3 = hf.y # Daumenseite im Ruhezustand
	var palm: Vector3 = hf.x * (-1.0 if side == "L" else 1.0)
	# Krümmung dreht Fingerrichtung zur Handfläche
	if axis_m.cross(hf.z).dot(palm) < 0: sgn = -1.0
	for i in 4:
		var nm := "%s_Finger%d" % [side, i + 1]
		var part := [0.38, 0.38, 0.24]
		var js := [nm, nm + "1", nm + "2"]
		for j in 3:
			_rot(js[j], axis_m, deg_to_rad(curl[i]) * part[j] * sgn)
	_rot2(side + "_Finger0", hf.z, deg_to_rad(thumb[1]) * (1.0 if side == "R" else -1.0), axis_m, deg_to_rad(thumb[0]) * sgn)
	_rot(side + "_Finger01", axis_m, deg_to_rad(thumb[0]) * 0.8 * sgn)
	_rot(side + "_Finger02", axis_m, deg_to_rad(thumb[0]) * 0.8 * sgn)

func _rot(n: String, axis_m: Vector3, ang: float) -> void:
	var i: int = b[n]
	var ax: Vector3 = (rest[n].basis.orthonormalized().inverse() * axis_m).normalized()
	sk.set_bone_pose_rotation(i, sk.get_bone_rest(i).basis.get_rotation_quaternion() * Quaternion(ax, ang))
func _rot2(n: String, a1: Vector3, g1: float, a2: Vector3, g2: float) -> void:
	var i: int = b[n]
	var inv: Basis = rest[n].basis.orthonormalized().inverse()
	sk.set_bone_pose_rotation(i, sk.get_bone_rest(i).basis.get_rotation_quaternion() * Quaternion((inv * a1).normalized(), g1) * Quaternion((inv * a2).normalized(), g2))
