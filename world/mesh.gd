class_name WMesh
## world/data/<жинақ>.dat ішіндегі модельдерді оқиды (tools/world/meshio.py шығарады).
static var _idx := {}
static var _raw := {}

static func info(pack: String) -> Dictionary:
	if not _idx.has(pack):
		_idx[pack] = JSON.parse_string(FileAccess.get_file_as_string("res://world/data/%s.json" % pack))
		_raw[pack] = FileAccess.get_file_as_bytes("res://world/data/%s.dat" % pack)
		if _idx[pack].has("_z"):
			_raw[pack] = _raw[pack].decompress(int(_idx[pack]["_z"]), FileAccess.COMPRESSION_DEFLATE)
	return _idx[pack]

## Шикі байттарды бірден вектор тізіміне айналдырады (Godot-тың өз жазу пішімі арқылы, циклсыз)
static func _cast(type: int, b: PackedByteArray, n: int) -> Variant:
	var h := PackedByteArray()
	h.resize(8)
	h.encode_s32(0, type)
	h.encode_s32(4, n)
	h.append_array(b)
	return bytes_to_var(h)

## mats: материал аты -> Material
## cut: {материал: үлес} үшбұрыштың бір бөлігін ғана алады (көлеңкеге арналған жеңіл көшірме)
static func make(pack: String, name: String, mats: Dictionary, cut := {}) -> ArrayMesh:
	var d: Dictionary = info(pack)[name]
	var b: PackedByteArray = _raw[pack]
	var m := ArrayMesh.new()
	for s in d.s:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		var v := int(s.v)
		a[Mesh.ARRAY_VERTEX] = _cast(TYPE_PACKED_VECTOR3_ARRAY, b.slice(int(s.p), int(s.p) + v * 12), v)
		a[Mesh.ARRAY_NORMAL] = _cast(TYPE_PACKED_VECTOR3_ARRAY, b.slice(int(s.n), int(s.n) + v * 12), v)
		a[Mesh.ARRAY_TEX_UV] = _cast(TYPE_PACKED_VECTOR2_ARRAY, b.slice(int(s.u), int(s.u) + v * 8), v)
		if s.has("c"):
			a[Mesh.ARRAY_COLOR] = _cast(TYPE_PACKED_COLOR_ARRAY, b.slice(int(s.c), int(s.c) + v * 16), v)
		var fl := 0
		if s.has("b"):                    # бастапқы (сүйек қозғалмағандағы) орны текстура үшін керек
			if s.has("m0"):                  # сюжет адамдарының беті: сөйлеу, күлкі, мұң, қабақ (face.gdshaderinc)
				for j in 4:
					var at := int(s["m%d" % j])
					a[Mesh.ARRAY_CUSTOM0 + j] = b.slice(at, at + v * 8)
					fl |= Mesh.ARRAY_CUSTOM_RGBA_HALF << (Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT + j * Mesh.ARRAY_FORMAT_CUSTOM_BITS)
			else:
				a[Mesh.ARRAY_CUSTOM0] = b.slice(int(s.p), int(s.p) + v * 12).to_float32_array()
				fl = Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
			a[Mesh.ARRAY_BONES] = b.slice(int(s.b), int(s.b) + v * 16).to_int32_array()
			a[Mesh.ARRAY_WEIGHTS] = b.slice(int(s.w), int(s.w) + v * 16).to_float32_array()
		if s.has("e"):
			a[Mesh.ARRAY_TEX_UV2] = _cast(TYPE_PACKED_VECTOR2_ARRAY, b.slice(int(s.e), int(s.e) + v * 8), v)
		var ni := int(int(s.ni) * float(cut.get(s.m, 1.0))) / 6 * 6 if cut.has(s.m) else int(s.ni)
		a[Mesh.ARRAY_INDEX] = b.slice(int(s.i), int(s.i) + ni * 4).to_int32_array()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, fl)
		if mats.has(s.m):
			m.surface_set_material(m.get_surface_count() - 1, mats[s.m])
	return m
