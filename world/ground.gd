class_name WGround extends MultiMeshInstance3D
## Бүкіл әлемнің жері. Жақында 1 м, алыста 128 м торға дейін өзі ірілейді (CDLOD).
## Биіктік файлы екі орынға бірдей қызмет етеді: видеокартаға сурет, кодқа сан.

const SIZE := Vector2(33000, 16000)
const PX := 5.0
const W := 6600
const H := 3200
const LEAF := 64.0
const TOP := 7
const REACH := 2.7
const STEP := 160.0
const ROCKY := 24.0

var raw: PackedByteArray
var tex: ImageTexture
var lo: PackedFloat32Array
var bw := 0
var bh := 0
var region: PackedByteArray
var mat: ShaderMaterial
var small: PackedFloat32Array
var drawn := 0
var _buf := PackedFloat32Array()
var _planes: Array[Plane]
var _eye := Vector3.ZERO
var _n := 0
var deck := Vector4.ZERO            # x, биіктігі, z, радиусы: сюжеттегі жерден биік алаң (сағаттың беті, көтергіш)

func setup() -> void:
	var img := Image.new()
	img.load_png_from_buffer(FileAccess.get_file_as_bytes("res://world/data/height.dat"))
	raw = img.get_data()
	tex = ImageTexture.create_from_image(img)
	var b := FileAccess.get_file_as_bytes("res://world/data/bounds.dat").to_float32_array()
	bw = ceili(W / 32.0)
	bh = ceili(H / 32.0)
	lo = b
	region = FileAccess.get_file_as_bytes("res://world/data/region.dat")
	mat = ShaderMaterial.new()
	mat.shader = preload("res://world/ground.gdshader")
	mat.set_shader_parameter("height_map", tex)
	for n in ["normal", "color", "m1", "m2"]:
		mat.set_shader_parameter(n + "_map", WTex.take(n))
	for n in ["light", "misc"]:
		mat.set_shader_parameter(n + "_map", load("res://world/data/%s.png" % n))
	for n in ["photo", "photo_n"]:
		mat.set_shader_parameter(n, load("res://world/data/%s.webp" % n))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _patch(64)
	mm.instance_count = 700
	multimesh = mm
	_buf.resize(700 * 16)
	custom_aabb = AABB(Vector3(-20000, -400, -12000), Vector3(40000, 2400, 24000))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	material_override = mat

func _patch(n: int) -> ArrayMesh:
	var v := PackedVector3Array()
	var ix := PackedInt32Array()
	for j in n + 1:
		for i in n + 1:
			v.append(Vector3(i, 0, j) / n)
	for j in n:
		for i in n:
			var a := j * (n + 1) + i
			if (i + j) % 2 == 0:
				ix.append_array([a, a + 1, a + n + 1, a + 1, a + n + 2, a + n + 1])
			else:
				ix.append_array([a, a + 1, a + n + 2, a, a + n + 2, a + n + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m

## Кез келген нүктенің биіктігі, метр. Шейдердегі есеппен бірдей.
func height(x: float, z: float) -> float:
	var u := clampf((x + SIZE.x * 0.5) / PX - 0.5, 0.0, W - 1.001)
	var v := clampf((z + SIZE.y * 0.5) / PX - 0.5, 0.0, H - 1.001)
	var i := int(u)
	var j := int(v)
	var fx := u - i
	var fy := v - j
	var o := (j * W + i) * 2
	var a := raw.decode_u16(o)
	var b := raw.decode_u16(o + 2)
	var c := raw.decode_u16(o + W * 2)
	var d := raw.decode_u16(o + W * 2 + 2)
	var y := ((a * (1.0 - fx) + b * fx) * (1.0 - fy) + (c * (1.0 - fx) + d * fx) * fy) / 32.0 - 256.0
	if deck.w > 0.0 and Vector2(x - deck.x, z - deck.z).length_squared() < deck.w * deck.w:
		return maxf(y, deck.y)
	return y

func normal(x: float, z: float, d := 4.0) -> Vector3:
	return Vector3(height(x - d, z) - height(x + d, z), 2.0 * d, height(x, z - d) - height(x, z + d)).normalized()

## Жердің түсі: аяқ астынан көтерілетін шаңға
func tint(x: float, z: float) -> Color:
	if WTex.hue == null:
		return Color(.45, .38, .28)
	var q := WTex.hue.get_size()
	return WTex.hue.get_pixel(clampi(int((x / SIZE.x + .5) * q.x), 0, q.x - 1), clampi(int((z / SIZE.y + .5) * q.y), 0, q.y - 1))

## Қай өлке: 0 теңіз, әйтпесе WData.rid нөмірі + 1
func land(x: float, z: float) -> int:
	var i := int((x + SIZE.x * 0.5) / 20.0)
	var j := int((z + SIZE.y * 0.5) / 20.0)
	return region[j * 1650 + i] if i >= 0 and j >= 0 and i < 1650 and j < 800 else 0

func bounds(x: float, z: float, s: float) -> Vector2:
	var i0 := maxi(0, int((x + SIZE.x * 0.5) / STEP))
	var j0 := maxi(0, int((z + SIZE.y * 0.5) / STEP))
	var i1 := mini(bw - 1, int((x + s - 0.01 + SIZE.x * 0.5) / STEP))
	var j1 := mini(bh - 1, int((z + s - 0.01 + SIZE.y * 0.5) / STEP))
	if i0 > i1 or j0 > j1:
		return Vector2(-300, -299)
	var a := 1e9
	var b := -1e9
	for j in range(j0, j1 + 1):
		for i in range(i0, i1 + 1):
			var k := (j * bw + i) * 2
			a = minf(a, lo[k])
			b = maxf(b, lo[k + 1])
	return Vector2(a, b)

var _cache := {}
func _bounds(x: float, z: float, s: float) -> Vector2:
	if s < STEP * 2:
		return bounds(x, z, s)
	var k := Vector3(x, z, s)
	if not _cache.has(k):
		_cache[k] = bounds(x, z, s)
	return _cache[k]

func draw(cam: Camera3D) -> void:
	_eye = cam.global_position
	_planes = cam.get_frustum()
	_n = 0
	var s := LEAF * (1 << TOP)
	var nx := ceili(SIZE.x / s) + 1
	var nz := ceili(SIZE.y / s) + 1
	for j in nz:
		for i in nx:
			_visit(-SIZE.x * 0.5 + i * s, -SIZE.y * 0.5 + j * s, TOP)
	drawn = _n
	multimesh.visible_instance_count = _n
	if _n:
		multimesh.buffer = _buf

func _visit(x: float, z: float, l: int) -> void:
	var s := LEAF * (1 << l)
	if x >= SIZE.x * 0.5 or z >= SIZE.y * 0.5:
		return
	var b := _bounds(x, z, s)
	if b.y < -45.0:                       # терең су астындағы жер бәрібір көрінбейді
		return
	var c := Vector3(x + s * 0.5, (b.x + b.y) * 0.5, z + s * 0.5)
	var e := Vector3(s * 0.5, (b.y - b.x) * 0.5 + 2.0, s * 0.5)
	for i in 6:
		if i == 1:
			continue
		var p := _planes[i]
		var n := p.normal
		if n.dot(c) - p.d > absf(n.x) * e.x + absf(n.y) * e.y + absf(n.z) * e.z:
			return
	if l > 0:
		var r := REACH * s * 0.5
		var dx := maxf(absf(_eye.x - c.x) - e.x, 0.0)
		var dy := maxf(absf(_eye.y - c.y) - e.y, 0.0)
		var dz := maxf(absf(_eye.z - c.z) - e.z, 0.0)
		if dx * dx + dy * dy + dz * dz < r * r:
			var h := s * 0.5
			_visit(x, z, l - 1)
			_visit(x + h, z, l - 1)
			_visit(x, z + h, l - 1)
			_visit(x + h, z + h, l - 1)
			return
	if _n >= 700:
		return
	var o := _n * 16
	_buf[o] = s; _buf[o + 1] = 0.0; _buf[o + 2] = 0.0; _buf[o + 3] = x
	_buf[o + 4] = 0.0; _buf[o + 5] = 1.0; _buf[o + 6] = 0.0; _buf[o + 7] = 0.0
	_buf[o + 8] = 0.0; _buf[o + 9] = 0.0; _buf[o + 10] = s; _buf[o + 11] = z
	var far := REACH * s
	_buf[o + 12] = far * 0.72; _buf[o + 13] = far * 0.97; _buf[o + 14] = float(l); _buf[o + 15] = 0.0
	_n += 1
