extends SceneTree
## Физикалық айдаһардың ұшуын әлемнің шын жерінде өлшейді (қала, ормансыз, тез жүктеледі).
## godot --headless --fixed-fps 60 --path . -s tests/soar.gd
var g: WGround
var me: WPlayer
var cam := Camera3D.new()
var bad := 0
var worst := 0.0
var cost := [0.0, 0]

func _initialize() -> void:
	g = WGround.new()
	root.add_child(cam)
	await process_frame
	WTex.begin()
	root.add_child(g)
	g.setup()
	me = WPlayer.new()
	root.add_child(me)
	me.setup(g, cam)
	await run()
	print("НӘТИЖЕ ұшу: ", "бәрі дұрыс" if bad == 0 else "%d қате" % bad, ", кадрға орташа %.2f мс, ең көп %.1f мс" % [cost[0] / cost[1], worst])
	quit(1 if bad else 0)

func ok(c: bool, t: String) -> void:
	print("  ДҰРЫС " if c else "  ҚАТЕ   ", t)
	bad += 0 if c else 1

func go(s: float, each := Callable()) -> void:
	for i in int(s * 60.0):
		await process_frame
		var t := Time.get_ticks_usec()
		me.tick(1.0 / 60.0)
		var ms := (Time.get_ticks_usec() - t) / 1000.0
		worst = maxf(worst, ms)
		cost[0] += ms
		cost[1] += 1
		if each.is_valid():
			each.call()

func up() -> float:
	return me.up_of(me.dragon.global_position)

func run() -> void:
	var d = me.dragon
	me.place(9400, -200, 300, 0)
	me.look.y = 0.0
	var y0 := 0.0
	await go(12)
	y0 = d.global_position.y
	print("еркін ұшу: %.0f м/с, биіктігі %.0f м, еңісі %.2f" % [d.speed, y0, d.pitch])
	ok(d.speed > 25 and d.speed < 62, "пернесіз де ұшады: %.0f м/с" % d.speed)
	await go(8)
	ok(absf(d.global_position.y - y0) < 25, "биіктігін сақтайды: 8 секундта %+.0f м" % (d.global_position.y - y0))
	me.auto = Vector4(0, 1, 0, 0)
	await go(10)
	var w_v: float = d.speed
	me.auto = Vector4(0, 1, 0, 1)
	await go(10)
	ok(w_v > 40, "W: %.0f м/с" % w_v)
	ok(d.speed > w_v + 8 and d.speed < 130, "Shift: %.0f м/с" % d.speed)
	me.look = Vector2(d.yaw + 1.5, 0)
	me.auto = Vector4.ZERO
	var n := [0]
	await go(5, func(): n[0] += 0 if absf(wrapf(d.yaw - me.look.x, -PI, PI)) < .12 else 1)
	ok(absf(wrapf(d.yaw - me.look.x, -PI, PI)) < .12, "бұрылды, %.1f с" % (n[0] / 60.0))
	me.look.y = .8
	y0 = d.global_position.y
	me.auto = Vector4(0, 1, 0, 0)
	await go(6)
	ok(d.global_position.y - y0 > 60, "көтеріледі: 6 секундта %+.0f м" % (d.global_position.y - y0))
	me.place(9400, -200, 420, 0)
	me.look.y = -1.2
	me.auto = Vector4(0, 0, 0, 1)
	var low := [1e9, 0.0]
	await go(12, func(): low[0] = minf(low[0], up()); low[1] = maxf(low[1], d.speed))
	ok(low[0] > 1.0 and low[0] < 30.0, "шүйілгенде жерге кірмейді: ең төменгі %.1f м, жылдамдығы %.0f м/с" % low)
	# Тауға қарай
	me.auto = Vector4(0, 1, 0, 1)
	var under := [1e9]
	for a in 6:
		me.place(10630 + a * 300, 700 - a * 900, 25, a * 1.05)
		me.look.y = -.05
		await go(7, func(): under[0] = minf(under[0], up()))
	ok(under[0] > 1.2, "алты бағытта тау-төбенің үстінен өтеді: ең жақыны %.1f м" % under[0])
	# Қону
	me.auto = Vector4.ZERO
	for a in 5:
		me.place(9870.0 + a * 90.0, -640.0 + a * 60.0, 22, a * 1.3)
		await go(1.5)
		me.on = "land"
		var t := [0.0]
		while me.on == "land" and t[0] < 15.0:
			await go(.1)
			t[0] += .1
		ok(me.on == "ride", "қонды: %.1f с" % t[0])
		await go(1.5)
		ok(absf(up() - 2.05) < .5 and d.speed < 1.0, "орнында тұр: биіктігі %.2f м, %.1f м/с" % [up(), d.speed])
	# Жүру, көтерілу
	me.auto = Vector4(0, 1, 0, 0)
	await go(4)
	ok(d.speed > 2.5, "жүреді: %.1f м/с" % d.speed)
	me.auto = Vector4(0, 1, 0, 1)
	await go(4)
	ok(d.speed > 6.0, "жүгіреді: %.1f м/с" % d.speed)
	me.auto = Vector4(0, 0, 1, 0)
	await go(.6)
	me.auto = Vector4.ZERO
	await go(.6)
	ok(me.on == "fly", "серпіліп көтерілді")
	await go(6)
	ok(me.on == "fly" and up() > 10, "ұшып кетті: %.0f м, %.0f м/с" % [up(), d.speed])
	# Шақыру
	for far in [90.0, 380.0, 900.0]:
		me.walk_at(Vector3(9920, 0, -620), 0.0)
		await go(.5)
		var q := Vector3(9920 - far, 0, -620)
		d.put(Vector3(q.x, g.height(q.x, q.z), q.z), 2.0, 0.0, true)
		await go(1)
		me._come(d.global_position.distance_to(me.eren.global_position))
		var t := 0.0
		await go(.5)
		while d.mode == WDragon.FLY and t < 60.0:
			await go(.25)
			t += .25
		await go(1)
		ok(d.mode == WDragon.GROUND and d.global_position.distance_to(me.eren.global_position) < 8.0, "%d м жерден шақырғанда келді: %.0f с, Еренге %.1f м" % [far, t, d.global_position.distance_to(me.eren.global_position)])
	# Мәзір: жерде тұрғанда қатады, жалғастырғанда орнында
	var spot: Vector3 = d.global_position
	d.hold(true)
	for i in 90:
		await process_frame
	d.hold(false)
	await go(.5)
	ok(d.global_position.distance_to(spot) < .3, "мәзірден қайтқанда орнында: %.2f м" % d.global_position.distance_to(spot))
	# Су үсті
	me.place(12000, 7600, 14, 0)
	me.look.y = -.5
	me.auto = Vector4(0, -1, 0, 0)
	await go(9)
	print("суда: күйі %s, биіктігі %.1f м" % [me.on, d.global_position.y])
	ok(d.global_position.y > -.8, "теңізде батпайды: %.1f м" % d.global_position.y)
	# Діріл: түзу ұшқанда басы мен денесі тербелмейді
	me.place(9400, -200, 300, 0)
	me.look.y = 0
	me.auto = Vector4(0, 1, 0, 0)
	await go(6)
	var c := [Vector3.ZERO, 0.0, Vector3.ZERO]
	await go(4, func():
		var o: Vector3 = d.global_position - cam.global_position
		if c[0] != Vector3.ZERO:
			c[1] = maxf(c[1], (o - c[0]).length())
		c[0] = o)
	ok(c[1] < .25, "камерада секірмейді: кадр сайын ең көбі %.0f см" % (c[1] * 100))
