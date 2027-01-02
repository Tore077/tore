class_name WSound extends Node
## Жел, теңіз, орман, түн, дауыл дыбысы және қанат қағысы.
var loops := {}
var shots: Array[AudioStreamPlayer] = []
var mood := .055                     # күй қаншалық қатты естіледі (сюжет өзгертеді)
var _i := 0
var _flap := 0.0
var _step := 0.0

func setup() -> void:
	for n in ["sea", "birds", "night", "storm", "flame"]:
		_loop(n, "res://world/data/%s.wav" % n)
	_loop("hum", "res://world/data/hum.wav")
	_loop("wind", "res://sounds/wind.wav")
	_loop("calm", "res://sounds/calm.wav")
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		shots.append(p)

func _loop(n: String, path: String) -> void:
	var s: AudioStreamWAV = load(path).duplicate()
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_end = int(s.get_length() * s.mix_rate)
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.volume_db = -80
	add_child(p)
	p.play()
	loops[n] = p

func master(v: float) -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(v, .0001)))
	AudioServer.set_bus_mute(0, v < .01)

func hit(path: String, vol := 0.0, pitch := 1.0) -> void:
	var p := shots[_i]
	_i = (_i + 1) % shots.size()
	p.stream = load(path)
	p.volume_db = vol
	p.pitch_scale = pitch
	p.play()

## Тұяқ дыбысы: өз ойнатқыштары бар, басқа дыбысты үзбейді
var _hoofs: Array[AudioStreamPlayer] = []
var _h := 0
func hoof(at: Vector3, k: float, land: float) -> void:
	if _hoofs.is_empty():
		for i in 6:
			var q := AudioStreamPlayer.new()
			add_child(q)
			_hoofs.append(q)
	var p := _hoofs[_h]
	_h = (_h + 1) % 6
	var hard := at.y > land + .3          # тақтай не тас: шыңылдап естіледі
	p.stream = load("res://world/data/%s%d.wav" % ["klok" if hard else "hoof", randi() % 3])
	p.volume_db = lerpf(-22.0, -5.0, sqrt(k))
	p.pitch_scale = randf_range(.90, 1.10)
	p.play()

func _to(n: String, v: float, dt: float) -> void:
	var p: AudioStreamPlayer = loops[n]
	p.volume_db = linear_to_db(maxf(.0001, lerpf(db_to_linear(p.volume_db), v, 1.0 - exp(-dt * 2.2))))

func tick(w, dt: float) -> void:
	var me: WPlayer = w.me
	var p := me.focus()
	var fly := me.on == "fly" or me.on == "land"
	var up := me.up_of(p)
	var sp := me.dragon.speed if fly else 0.0
	_to("wind", clampf(sp / 95.0, 0, 1) * .75 + clampf(up / 500.0, 0, 1) * .12 + w.day.storm * .16 * (1.0 - w.sacred.hush), dt)
	loops.wind.pitch_scale = lerpf(.8, 1.5, clampf(sp / 110.0, 0, 1))
	var hu: float = w.sacred.hush                  # қасиетті айдаһардың қасында бәрі тынады
	var still := 1.0 - hu
	_to("hum", hu * .42, dt)
	var h: float = w.ground.height(p.x, p.z)
	var coast: float = 1.0 - clampf((h - 1.0) / 14.0, 0, 1)
	_to("sea", coast * clampf(1.0 - up / 260.0, 0, 1) * .55, dt)
	var wood: float = 1.0 if w.land in ["sybyr", "taj", "qus", "tylsym", "pyraq", "aral", "alyp", "griffin"] else .15
	var low := clampf(1.0 - up / 110.0, 0, 1) * (1.0 if h > 1.0 else 0.0)
	_to("birds", wood * low * (1.0 - w.day.night()) * .42 * still, dt)
	_to("night", wood * low * w.day.night() * .30 * still, dt)
	_to("storm", w.storm.deep * .95, dt)
	_to("flame", me.dragon.hot * .8, dt)
	_to("calm", .16 if w.ui.state != "play" else mood * still, dt)
	for e in me.dragon.heard():                    # физикалық айдаһар: қанаты мен аяғы қашан соқса, дыбысы сонда
		if e[0] == "gust" and not me.low():
			hit("res://world/data/flap.wav", linear_to_db(.25 + .55 * me.dragon.flap), e[1] * randf_range(1.1, 1.35))
		elif e[0] == "thud":
			hit("res://sounds/thud.wav", -5.0 if e[1] <= 1.0 else -17.0, e[1])
	if fly and me.dragon is WMount:
		pass
	elif fly:
		var k := floorf((me.dragon.phase - 1.0) / TAU)
		if k > _flap and me.dragon.flap > .3:
			hit("res://world/data/flap.wav", linear_to_db(.25 + .55 * me.dragon.flap), randf_range(.85, 1.1))
		_flap = k
	elif me.on == "foot" and me.eren.grounded and not me.eren.swim:
		var k := floorf(me.eren.ph / PI)
		if k > _step:
			hit("res://sounds/step.wav", -16, randf_range(.8, 1.15))
		_step = k
	elif me.on != "steed":
		var k := floorf(me.dragon.step / PI)
		if k > _step and me.dragon.walk > .3:
			hit("res://world/data/flap.wav", -9, .55)
		_step = k
