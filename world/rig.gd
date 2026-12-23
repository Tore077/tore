class_name WRig extends Node3D
## Сүйегі бар модель. Барлық сүйектің бастапқы бұрышы нөл, сондықтан бұрылыстар әлем осьтерімен оңай беріледі.
var sk := Skeleton3D.new()
var id := {}
var mesh: MeshInstance3D
var pose := {}                      # сүйек -> Vector3 (радиан, x еңіс, y бұрылыс, z қисаю)
var rest := {}
var tip := {}
var mom := {}
var mats := {}

func build(pack: String, name_: String, materials: Dictionary, lod_name := "") -> void:
	mats = materials
	var d: Dictionary = WMesh.info(pack)[name_]
	add_child(sk)
	for b in d.bones:
		var i := sk.add_bone(b.n)
		id[b.n] = i
		var p := Vector3(b.a[0], b.a[1], b.a[2])
		rest[b.n] = p
		tip[b.n] = Vector3(b.b[0], b.b[1], b.b[2])
		mom[b.n] = b.p
		if b.p != null:
			sk.set_bone_parent(i, id[b.p])
			p -= rest[b.p]
		sk.set_bone_rest(i, Transform3D(Basis(), p))
		sk.set_bone_pose_position(i, p)
	mesh = _part(pack, name_, materials)
	if lod_name != "":
		mesh.visibility_range_end = 130.0
		var far := _part(pack, lod_name, materials)
		far.visibility_range_begin = 130.0

func _part(pack: String, n: String, m: Dictionary) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = WMesh.make(pack, n, m)
	sk.add_child(mi)
	mi.skeleton = NodePath("..")
	mi.skin = sk.create_skin_from_rest_transforms()
	mi.extra_cull_margin = 6.0
	return mi

func turn(b: String, x := 0.0, y := 0.0, z := 0.0) -> void:
	pose[b] = Vector3(x, y, z)

static func _frame(d: Vector3, up: Vector3) -> Basis:
	var z := d.normalized()
	var x := up.cross(z).normalized()
	return Basis(x, z.cross(x), z)

## Сүйектер қай жаққа қарауы керек екенін бағытпен береміз: {аты: [бағыт, үсті]}. Бұрылыстарын өзі есептейді.
func aim(want: Dictionary) -> Dictionary:
	var glob := {}
	var o := {}
	for b in rest:                       # ата-анасы әрқашан бұрын тұрады
		var up: Quaternion = glob.get(mom[b], Quaternion.IDENTITY) if mom[b] != null else Quaternion.IDENTITY
		if want.has(b):
			var q := (_frame(want[b][0], want[b][1]) * _frame(tip[b] - rest[b], Vector3.UP).inverse()).get_rotation_quaternion()
			o[b] = (up.inverse() * q).normalized()
			glob[b] = q
		else:
			glob[b] = up
	return o

## k: қаншалық тез жаңа қалыпқа келеді (0..1)
func flush(k := 1.0) -> void:
	for b in pose:
		var q: Quaternion = pose[b] if pose[b] is Quaternion else Quaternion.from_euler(pose[b])
		var i: int = id[b]
		sk.set_bone_pose_rotation(i, q if k >= 1.0 else sk.get_bone_pose_rotation(i).slerp(q, k))

func at(b: String) -> Transform3D:
	return sk.global_transform * sk.get_bone_global_pose(id[b])
