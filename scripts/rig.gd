class_name Rig extends Node3D
## Дайын модель: анимация, түс, сүйекке зат байлау, қолды нысанаға созу.

class Pose extends SkeletonModifier3D:
	var scales := {}     # сүйек -> масштаб
	var turns := {}      # сүйек -> бұрылу (модель кеңістігінде)
	var arms := []       # {up, low, tip, goal, pole, amount}
	func _process_modification() -> void:
		var sk := get_skeleton()
		if not sk:
			return
		for b in scales:
			sk.set_bone_pose_scale(b, sk.get_bone_rest(b).basis.get_scale() * scales[b])
		for b in turns:
			var p := sk.get_bone_global_pose(b)
			p.basis = Basis(turns[b]) * p.basis
			sk.set_bone_global_pose(b, p)
		var inv := sk.global_transform.affine_inverse()
		for a in arms:
			if a.amount < 0.01:
				continue
			var up := sk.get_bone_global_pose(a.up)
			var low := sk.get_bone_global_pose(a.low)
			var tip := sk.get_bone_global_pose(a.tip)
			var l1 := up.origin.distance_to(low.origin)
			var l2 := low.origin.distance_to(tip.origin)
			var goal: Vector3 = tip.origin.lerp(inv * (a.goal as Vector3), a.amount)
			var d := goal - up.origin
			var len := clampf(d.length(), absf(l1 - l2) + 0.0001, (l1 + l2) * 0.998)
			var dir := d.normalized()
			var pole: Vector3 = (inv.basis * (a.pole as Vector3)).normalized()
			pole = (pole - dir * pole.dot(dir)).normalized()
			var x := (l1 * l1 - l2 * l2 + len * len) / (2.0 * len)
			var elbow := up.origin + dir * x + pole * sqrt(maxf(l1 * l1 - x * x, 0.0))
			_aim(sk, a.up, low.origin, elbow)
			_aim(sk, a.low, sk.get_bone_global_pose(a.tip).origin, up.origin + dir * len)
	func _aim(sk: Skeleton3D, b: int, from: Vector3, to: Vector3) -> void:
		var p := sk.get_bone_global_pose(b)
		var u := (from - p.origin).normalized()
		var v := (to - p.origin).normalized()
		if u.dot(v) > 0.99999:
			return
		p.basis = Basis(Quaternion(u, v)) * p.basis
		sk.set_bone_global_pose(b, p)

static var fine := false     # жаңа бөлік: тегіс бет, қабыршақ пен мата бедері
static var made_fine := {}

## Қырлы модельді тегістейді, тыныш қалпындағы орнын CUSTOM0/1-ге жазады.
static func refine(src: Mesh) -> ArrayMesh:
	if made_fine.has(src):
		return made_fine[src]
	var sum := {}
	var all := []
	var span := src.get_aabb().size.length()
	for s in src.get_surface_count():
		var arr := src.surface_get_arrays(s)
		all.append(arr)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		for i in vs.size():
			sum.get_or_add((vs[i] / span * 4000.0).round(), []).append(ns[i])
	var out := ArrayMesh.new()
	for s in all.size():
		var arr: Array = all[s]
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var c0 := PackedFloat32Array()
		var c1 := PackedFloat32Array()
		for i in vs.size():
			var n := Vector3.ZERO
			for o: Vector3 in sum[(vs[i] / span * 4000.0).round()]:
				if o.dot(ns[i]) > 0.3:
					n += o
			n = n.normalized() if n.length() > 0.01 else ns[i]
			c0.append_array([vs[i].x / span, vs[i].y / span, vs[i].z / span, 0.0])
			c1.append_array([ns[i].x, ns[i].y, ns[i].z, 0.0])
			ns[i] = n
		arr[Mesh.ARRAY_NORMAL] = ns
		arr[Mesh.ARRAY_TANGENT] = null
		arr[Mesh.ARRAY_CUSTOM0] = c0
		arr[Mesh.ARRAY_CUSTOM1] = c1
		var flags := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
		if arr[Mesh.ARRAY_BONES] != null and arr[Mesh.ARRAY_BONES].size() == vs.size() * 8:
			flags |= Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, flags)
		out.surface_set_material(s, src.surface_get_material(s))
	made_fine[src] = out
	return out

## Материалдың атына қарай бедері: [сурет, өлшемі, тереңдігі]
static func grainy(file: String, id: String) -> Array:
	if "Eye" in id or "Pupil" in id or "Eyebrow" in id:
		return ["weave", 1.0, 0.0]
	if file == "wyvern":
		return ["scale", 3.2, 0.62] if "Main" in id or "Eyes" in id else ["scale", 5.0, 0.4]
	if file in ["deer", "stag", "wolf", "fox", "husky"]:
		return ["turf", 5.0, 0.16]
	if "Skin" in id:
		return ["soil", 9.0, 0.05]
	if "Hair" in id or "White" in id:
		return ["wood", 7.0, 0.5]
	if "Metal" in id or "Gold" in id:
		return ["rock", 5.0, 0.15]
	return ["weave", 9.0, 0.42]

var model: Node3D
var skel: Skeleton3D
var anim: AnimationPlayer
var pose := Pose.new()
var clips := {}
var mats := []
var now := ""

## paint: материал аты -> [түс, жарқырау, металл]
func _init(file: String, k: float, paint: Dictionary, drop := []) -> void:
	model = (load("res://models/%s.glb" % file) as PackedScene).instantiate()
	add_child(model)
	model.scale *= k
	skel = model.find_children("*", "Skeleton3D", true, false)[0]
	anim = model.find_children("*", "AnimationPlayer", true, false)[0]
	for n in anim.get_animation_list():
		var short := n.get_slice("|", n.get_slice_count("|") - 1)
		if not clips.has(short):
			clips[short] = n
		if short in ["Idle", "Idle_Neutral", "Idle_Sword", "Idle_2", "Idle_2_HeadLow", "Attacking_Idle", "Walk", "Run", "Gallop", "Eating", "Dragon_Flying"]:
			anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	var made := {}
	for m: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		m.visible = not String(m.name) in drop
		m.extra_cull_margin = 3.0
		if fine:
			m.mesh = refine(m.mesh)
		for s in m.mesh.get_surface_count():
			var src := m.mesh.surface_get_material(s) as BaseMaterial3D
			var id := String(m.name) + "/" + src.resource_name
			var how = paint.get(id, paint.get(src.resource_name, [src.albedo_color]))
			if how.is_empty():
				# Бос тізім: бұл бөлшек көрінбейді (мысалы, тымақ астындағы тәж)
				var none := StandardMaterial3D.new()
				none.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				none.albedo_color = Color(0, 0, 0, 0)
				m.set_surface_override_material(s, none)
				continue
			var gr := grainy(file, src.resource_name) if fine else []
			var key := str(how) + str(gr)
			if not made.has(key):
				var mt := Kit.mat(how[0], how[1] if how.size() > 1 else 0.0, 0.0).duplicate() as ShaderMaterial
				mt.set_shader_parameter("metal", how[2] if how.size() > 2 else 0.0)
				if fine:
					mt.shader = preload("res://shaders/skin.gdshader")
					mt.set_shader_parameter("pic", Land.pic(gr[0] + ("_c.jpg")))
					mt.set_shader_parameter("relief", Land.pic(gr[0] + "_n.png"))
					mt.set_shader_parameter("size", gr[1])
					mt.set_shader_parameter("depth", gr[2])
					mt.set_shader_parameter("rim", 0.1)
				made[key] = mt
				mats.append(mt)
			m.set_surface_override_material(s, made[key])
	skel.add_child(pose)

func _rel(n: Node3D) -> Transform3D:
	var t := n.transform
	while n != model:
		n = n.get_parent()
		t = n.transform * t
	return t

func bone(n: String) -> int:
	return skel.find_bone(n)

## Сүйекке байланған түйін: осьтері модельмен бірдей, өлшемі метрмен.
func hold(n: String) -> Node3D:
	var at := BoneAttachment3D.new()
	skel.add_child(at)
	at.bone_name = n
	var r := _rel(skel) * skel.get_bone_global_rest(bone(n))
	var h := Node3D.new()
	h.transform = r.affine_inverse() * Transform3D(Basis.IDENTITY, r.origin)
	at.add_child(h)
	return h

func arm(up: String, low: String, tip: String, pole: Vector3) -> Dictionary:
	var a := {up = bone(up), low = bone(low), tip = bone(tip), goal = Vector3.ZERO, pole = pole, amount = 0.0}
	pose.arms.append(a)
	return a

func tip(n: String) -> Vector3:
	return (skel.global_transform * skel.get_bone_global_pose(bone(n))).origin

func play(n: String, speed := 1.0, blend := 0.18, again := false) -> void:
	if now == n and not again:
		anim.speed_scale = speed
		return
	now = n
	anim.speed_scale = speed
	if again:
		anim.stop(true)
	anim.play(clips[n], blend)

func flash(v: float) -> void:
	for m in mats:
		m.set_shader_parameter("flash", v)
