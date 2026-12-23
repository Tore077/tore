class_name WTex
## Үлкен суреттер (бояу, маска, нормаль) WebP күйінде сақталады, ойын ашылғанда қатар ағындарда ашылады.
## Сондықтан ойынның файлы әлдеқайда кіші болады.
const LIST := ["normal", "color", "m1", "m2", "far", "far_n"]
static var _job := {}
static var _img := {}
static var _tex := {}
static var _mx := Mutex.new()

static func begin() -> void:
	for n in LIST:
		if not _tex.has(n) and not _job.has(n):
			_job[n] = WorkerThreadPool.add_task(_read.bind(n))

static func _read(n: String) -> void:
	var i := Image.new()
	i.load_webp_from_buffer(FileAccess.get_file_as_bytes("res://world/data/%s.webp" % n))
	var o := [i]
	if n.begins_with("far"):
		o = []
		for k in i.get_height() / i.get_width():
			o.append(i.get_region(Rect2i(0, k * i.get_width(), i.get_width(), i.get_width())))
	elif n == "normal":
		i.convert(Image.FORMAT_RG8)
	for q in o:
		q.generate_mipmaps()
	_mx.lock()
	_img[n] = o
	_mx.unlock()

static func take(n: String) -> Texture:
	if _tex.has(n):
		return _tex[n]
	if not _job.has(n):
		_read(n)
	else:
		WorkerThreadPool.wait_for_task_completion(_job[n])
	var o: Array = _img[n]
	if o.size() == 1:
		_tex[n] = ImageTexture.create_from_image(o[0])
	else:
		var a: Array[Image] = []
		a.assign(o)
		var t := Texture2DArray.new()
		t.create_from_images(a)
		_tex[n] = t
	_img.erase(n)
	return _tex[n]
