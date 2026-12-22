extends SceneTree
## Аңғардағы нысандарды Unreal-ға арналған glb файлдарына шығарады.
## godot --headless --path . -s tools/export_props.gd
const OUT := "res://unreal/SongyAidahar/WorldData/props/"

class Stub extends Node3D:
	var time := 0.0
	var speaking = null
	var hero := Node3D.new()
	var cam := Node3D.new()
	var world = null
	func sfx(_a, _b := 1.0) -> void: pass

var mats := {}
var info := {}
var props := {}
var lamps := []

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var g := Stub.new()
	var v := Valley.new(g)
	g.world = v
	var zones := {"mouth": Valley.START, "lake": Valley.LAKE, "camp": Valley.CAMP, "auyl": Valley.AUYL, "grove": Valley.GROVE, "smith": Valley.SMITH, "stones": Valley.WOLF, "gate": Valley.GATE, "ribbon": Valley.CROSS, "arena": Valley.ARENA, "nest_ice": Valley.NESTS.ice, "nest_stone": Valley.NESTS.stone, "nest_wood": Valley.NESTS.wood}
	for z in zones:
		var c: Vector3 = zones[z]
		var base := Vector3(c.x, v.land(c.x, c.z), c.z)
		if z == "lake": base.y = 0.0
		var i := 0
		var loose := []
		for n: Node3D in v.zones.get(z, []):
			if n is OmniLight3D:
				_lamp(z, n, base)
			elif n is MeshInstance3D:
				loose.append([n, Transform3D(Basis(), -base) * n.transform])
			elif not n is GPUParticles3D and not n is CPUParticles3D:
				var parts := []
				_walk(n, Transform3D(), parts, z, base, n.transform)
				if parts.size():
					i += 1
					_save("%s_%02d" % [z, i], parts, n.transform.origin - base, n.transform.basis, z)
		if loose.size():
			_save(z, loose, Vector3.ZERO, Basis(), z)
	# Жеке нысандар
	for it in [["giant", Folk.Giant.new(g)], ["griffin", Folk.Griffin.new(g, Vector3.ZERO)]]:
		var parts := []
		it[1].transform = Transform3D()
		_walk(it[1], Transform3D(), parts, "", Vector3.ZERO, Transform3D())
		_save(it[0], parts, Vector3.ZERO, Basis(), "")
	var fire := Node3D.new()
	var keep := v.get_child_count()
	v._fire(Vector3.ZERO)
	var parts := []
	for k in range(keep, v.get_child_count()):
		if v.get_child(k) is MeshInstance3D: parts.append([v.get_child(k), v.get_child(k).transform])
	_save("campfire", parts, Vector3.ZERO, Basis(), "")
	var sheep := Node3D.new()
	Kit.part(sheep, Kit.lump(0.36, 0.4, 1, 18), Kit.rock(Color("efe8da"), Color("a89c8a"), 0.0, 2.2, 0.12), Vector3(0, 0.62, 0), Vector3.ZERO, Vector3(0.95, 0.9, 1.35))
	var dark := Kit.mat(Color("2c2220"), 0.0, 0.4)
	Kit.part(sheep, Kit.tube([Vector3(0, 0.8, 0.42), Vector3(0, 0.86, 0.62), Vector3(0, 0.74, 0.82)], 0.13, 0.07, 9), dark)
	for s in [-1, 1]:
		Kit.part(sheep, Kit.tube([Vector3(0.09 * s, 0.93, 0.56), Vector3(0.2 * s, 0.95, 0.5), Vector3(0.22 * s, 0.82, 0.55), Vector3(0.16 * s, 0.78, 0.62)], 0.035, 0.008, 6), Kit.mat(Color("c9b48c")))
		for z in [0.25, -0.28]: Kit.part(sheep, Kit.cone(0.045, 0.035, 0.45, 7), dark, Vector3(0.16 * s, 0.23, z))
	parts = []
	_walk(sheep, Transform3D(), parts, "", Vector3.ZERO, Transform3D())
	_save("sheep", parts, Vector3.ZERO, Basis(), "")
	var f := FileAccess.open(OUT + "props.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({materials = info, props = props, lamps = lamps}, " "))
	f.close()
	print("EXPORTED ", props.size(), " props, ", info.size(), " materials, ", lamps.size(), " lamps")
	quit()

func _walk(n: Node, t: Transform3D, out: Array, z: String, base: Vector3, outer: Transform3D) -> void:
	for c in n.get_children():
		if c is OmniLight3D:
			var l := c as OmniLight3D
			var w := outer * t * l.transform
			if z != "": lamps.append({zone = z, at = _v(w.origin - base), color = l.light_color.to_html(false), energy = l.light_energy, reach = l.omni_range})
		elif c is MeshInstance3D:
			out.append([c, t * c.transform])
			_walk(c, t * c.transform, out, z, base, outer)
		elif c is Node3D and not c is CPUParticles3D:
			_walk(c, t * c.transform, out, z, base, outer)

func _lamp(z: String, l: OmniLight3D, base: Vector3) -> void:
	lamps.append({zone = z, at = _v(l.position - base), color = l.light_color.to_html(false), energy = l.light_energy, reach = l.omni_range})

func _v(p: Vector3) -> Array:
	return [snappedf(p.x, 0.001), snappedf(p.y, 0.001), snappedf(p.z, 0.001)]

func _mat(m: Material) -> StandardMaterial3D:
	if mats.has(m): return mats[m]
	var id := "m%02d" % mats.size()
	var s := StandardMaterial3D.new()
	s.resource_name = id
	var d := {kind = "flat"}
	if m is ShaderMaterial:
		var get_p := func(n: String, def): var x = m.get_shader_parameter(n); return def if x == null else x
		var c: Color = get_p.call("tint", Color.WHITE)
		s.albedo_color = c
		d.tint = c.to_html(false)
		d.glow = get_p.call("glow", 0.0)
		if m.shader.resource_path.ends_with("rock.gdshader"):
			d.kind = "rock"
			d.deep = (get_p.call("deep", Color.BLACK) as Color).to_html(false)
			d.snow = get_p.call("snow", 0.0)
			d.size = get_p.call("size", 0.2)
			d.rough = get_p.call("rough", 0.85)
		else:
			d.metal = get_p.call("metal", 0.0)
	elif m is StandardMaterial3D:
		s.albedo_color = Color(m.albedo_color, 1)
		d.kind = "clear" if m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED else "ice"
		d.tint = m.albedo_color.to_html(false)
		d.alpha = m.albedo_color.a
	mats[m] = s
	info[id] = d
	return s

func _save(name: String, parts: Array, at: Vector3, basis: Basis, zone: String) -> void:
	var by := {}
	for p in parts:
		var m := _mat(p[0].material_override)
		if not by.has(m):
			by[m] = SurfaceTool.new()
			by[m].begin(Mesh.PRIMITIVE_TRIANGLES)
		for s in p[0].mesh.get_surface_count():
			# Түс пен UV-сіз таза геометрия, барлық бөлшек бірдей пішімде
			var arr: Array = p[0].mesh.surface_get_arrays(s)
			var idx = arr[Mesh.ARRAY_INDEX]
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			var t: Transform3D = p[1]
			var nb := t.basis.inverse().transposed()
			var flip := t.basis.determinant() < 0
			var order: Array = range(vs.size()) if idx == null or idx.is_empty() else Array(idx)
			for k in range(0, order.size(), 3):
				for j in ([0, 2, 1] if flip else [0, 1, 2]):
					var i: int = order[k + j]
					by[m].set_normal((nb * ns[i]).normalized())
					by[m].set_uv(Vector2.ZERO)
					by[m].add_vertex(t * vs[i])
	var mesh := ArrayMesh.new()
	for m in by:
		by[m].index()
		by[m].commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, m)
	mesh.resource_name = name
	var root3 := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.name = name
	root3.add_child(mi)
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	doc.append_from_scene(root3, st)
	doc.write_to_filesystem(st, OUT + name + ".glb")
	var b := mesh.get_aabb()
	props[name] = {zone = zone, at = _v(at), basis = [_v(basis.x), _v(basis.y), _v(basis.z)], size = _v(b.size), slots = by.keys().map(func(x): return x.resource_name)}
	root3.free()
