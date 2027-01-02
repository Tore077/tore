class_name WLook
## Денелердің материалдары.
static func skin(p: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://world/skin.gdshader")
	m.set_shader_parameter("skins", load("res://world/data/skins.webp"))
	for k in p:
		m.set_shader_parameter(k, p[k])
	return m

## Нағыз тас: жердің жартас текстурасымен
static func rock(p: Dictionary) -> ShaderMaterial:
	p.layer = 0.0
	var m := skin(p)
	m.set_shader_parameter("skins", load("res://world/data/tiles.webp"))
	return m

static func other(shader: String, p := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://world/%s.gdshader" % shader)
	if not shader in ["feather", "hair", "mane"]:
		m.set_shader_parameter("skins", load("res://world/data/skins.webp"))
	for k in p:
		m.set_shader_parameter(k, p[k])
	return m

#                терісі, бауыры, реңкі, жарғағы, жарғақтан өтетін жарық, көзі
const WYRM := {
	hero = [Color(.085, .080, .085), Color(.34, .19, .11), Color(.30, .09, .05), Color(.20, .050, .038), Color(1.0, .27, .10), Color(1.0, .62, .12)],
	ulan = [Color(.17, .19, .17), Color(.42, .40, .33), Color(.10, .26, .22), Color(.12, .17, .15), Color(.45, .85, .65), Color(.35, 1.0, .75)],
	ice = [Color(.42, .52, .60), Color(.72, .80, .85), Color(.18, .30, .42), Color(.30, .44, .55), Color(.55, .85, 1.0), Color(.5, .9, 1.0)],
	stone = [Color(.23, .22, .20), Color(.36, .34, .30), Color(.16, .18, .12), Color(.20, .18, .16), Color(.8, .65, .45), Color(1.0, .75, .3)],
	fire = [Color(.16, .045, .03), Color(.40, .15, .06), Color(.03, .025, .025), Color(.28, .05, .02), Color(1.0, .30, .05), Color(1.0, .45, .05)],
	night = [Color(.05, .045, .055), Color(.19, .13, .12), Color(.03, .02, .035), Color(.09, .05, .065), Color(.62, .20, .42), Color(.80, .92, 1.0)],
	wood = [Color(.10, .15, .07), Color(.28, .29, .15), Color(.20, .13, .06), Color(.13, .17, .07), Color(.65, .95, .25), Color(.9, .9, .3)],
	steppe = [Color(.36, .25, .10), Color(.60, .47, .26), Color(.20, .12, .05), Color(.40, .24, .08), Color(1.0, .72, .25), Color(1.0, .8, .3)],
	ai = [Color(.40, .47, .54), Color(.72, .76, .78), Color(.20, .30, .42), Color(.34, .44, .56), Color(.62, .82, 1.0), Color(.95, .80, .35)],
	wyvern = [Color(.24, .10, .055), Color(.42, .25, .14), Color(.08, .05, .045), Color(.30, .10, .045), Color(1.0, .42, .15), Color(1.0, .7, .2)],
}
static func wyrm(k: String) -> Dictionary:
	var c: Array = WYRM[k]
	var eye := StandardMaterial3D.new()
	eye.albedo_color = c[5]
	eye.emission_enabled = true
	eye.emission = c[5]
	eye.emission_energy_multiplier = 0.7
	eye.roughness = 0.1
	return {skin = skin({tone = c[0], under = c[1], accent = c[2], layer = 3.0, size_a = 1.5, size_b = .42, bump = 1.1, rough = .50}),
		horn = skin({tone = Color(.05, .045, .04), under = Color(.30, .26, .20), accent = Color(.12, .10, .08), layer = 1.0, size_a = 1.0, size_b = .3, rough = .42, horn = 1.0}),
		web = other("web", {tone = c[3], thru = c[4]}), eye = eye}

## Бес түрдің және қарт Ұланның өз денесі (tools/world/drakes.py): терісі WYRM кестесінен, қосымшасы осы жерден
static func drake(k: String) -> Dictionary:
	var m := wyrm(k)
	var c: Array = WYRM[k]
	m.eye = other("eye", {iris = c[5], glow = .9})
	match k:
		"ice":                                # аппақ інжу қабыршақ, арасы мұздай көк, үстінде қырау
			m.skin = hide({tone = Color(.50, .52, .53), under = Color(.74, .71, .66), accent = Color(.33, .42, .50), worn = Color(.92, .92, .90), deep = Color(.07, .12, .18), grain = .95, wear = .70, rough = .42, gloss = .6, sheen = .35, dust = Color(.90, .94, .97), dusty = .25})
			m.horn = horn(Color(.36, .36, .36), Color(.86, .85, .81), .34)
			m.web = other("web", {tone = Color(.50, .50, .50), thru = Color(.80, .90, 1.0), vein = Color(.20, .24, .30), film = 1.0})
			m.gem = other("gem", {pale = Color(.34, .62, .80), deep = Color(.02, .10, .21), glow = .10})
		"stone":                              # жарылған ірі тақта, үстінде мүк
			m.web = other("web", {tone = Color(.30, .27, .22), thru = c[4], vein = Color(.12, .09, .07), film = 1.0, torn = .5})
			m.skin = hide({tone = Color(.27, .255, .23), under = Color(.42, .38, .32), accent = Color(.20, .19, .14), worn = Color(.60, .57, .50), deep = Color(.025, .022, .018), grain = 1.7, fold = .8, wear = .6, rough = .88, gloss = .25, bump = 1.35, dust = Color(.13, .19, .05), dusty = .75})
			m.horn = horn(Color(.12, .11, .10), Color(.42, .39, .33), .75)
			m.rock = rock({tone = Color(.20, .19, .175), under = Color(.42, .40, .35), accent = Color(.17, .23, .08), size_a = 2.4, size_b = .7, bump = 1.3, rough = .95, gloss = .15, horn = 1.0})
			m.moss = other("feather", {tone = Color(.13, .22, .05), bar = Color(.30, .36, .10), hair = 1.0})
		"fire":                               # қан қызыл қабыршақ, бауыры ақшыл, мүйізі мен тікені қара, арасынан от көрінеді
			m.skin = hide({tone = Color(.34, .030, .026), under = Color(.62, .40, .22), accent = Color(.15, .012, .014), worn = Color(.58, .13, .085), deep = Color(.035, .004, .004), grain = 1.05, wear = .45, rough = .52, gloss = .36, sheen = .06, hot = Vector3(1.5, .20, .02)})
			m.horn = horn(Color(.030, .022, .020), Color(.20, .10, .07), .34)
			m.web = other("web", {tone = Color(.36, .030, .022), thru = Color(1.0, .22, .07), vein = Color(.06, .008, .006), film = 1.0, torn = .35})
		"night":                              # түн айдаһары: от айдаһарының денесі, бірақ көмірдей қара, арасы күлгін, қанаты қошқыл күрең
			m.skin = hide({tone = Color(.034, .030, .038), under = Color(.19, .125, .115), accent = Color(.055, .022, .060), worn = Color(.16, .125, .145), deep = Color(.006, .004, .008), grain = 1.05, wear = .50, rough = .50, gloss = .35, sheen = .08, fold = .9})
			m.horn = horn(Color(.055, .045, .045), Color(.50, .42, .33), .36)
			m.web = other("web", {tone = Color(.085, .045, .062), thru = Color(.62, .20, .42), vein = Color(.020, .010, .018), film = 1.0, torn = .6})
		"wood":                               # қабықтай ұзын қабыршақ, мүк пен жапырақ
			m.web = other("web", {tone = Color(.20, .28, .08), thru = Color(.65, .95, .25), vein = Color(.09, .10, .03), film = 1.0})
			m.skin = hide({tone = Color(.17, .125, .07), under = Color(.42, .36, .21), accent = Color(.10, .15, .05), worn = Color(.44, .37, .24), deep = Color(.02, .016, .008), grain = .9, fold = .7, fine = 5.0, wear = .5, rough = .85, gloss = .2, bump = 1.2, dust = Color(.085, .14, .035), dusty = .9})
			m.horn = horn(Color(.13, .09, .05), Color(.40, .32, .20), .7)
			m.bark = skin({tone = Color(.16, .10, .055), under = Color(.34, .25, .14), accent = Color(.14, .20, .06), layer = 5.0, size_a = .7, size_b = .25, bump = 1.0, rough = .9, gloss = .15, horn = 1.0})
			m.leaf = other("feather", {tone = Color(.10, .24, .035), tip = Color(.46, .30, .04), bar = Color(.26, .42, .07), leafy = 1.0})
		"steppe":                             # алтын құм түсті, ұсақ тегіс қабыршақ, арыстандай жал
			m.skin = hide({tone = Color(.40, .25, .085), under = Color(.66, .52, .30), accent = Color(.24, .125, .04), worn = Color(.80, .64, .36), deep = Color(.05, .025, .008), grain = .70, wear = .6, rough = .50, gloss = .5, sheen = .2})
			m.horn = horn(Color(.07, .055, .045), Color(.40, .30, .19), .45)
			m.web = other("web", {tone = Color(.42, .22, .07), thru = Color(1.0, .66, .22), vein = Color(.16, .06, .02), film = 1.0})
			m.mane = jal(Color(.90, .60, .25))
		"hero":                               # біздің айдаһар: жез қабыршақ, ойығында анасы Ұланның көк-жасылы
			m.skin = hide({tone = Color(.30, .115, .048), under = Color(.62, .42, .20), accent = Color(.055, .19, .18), worn = Color(.88, .56, .28), deep = Color(.012, .045, .045), grain = .85, wear = .6, rough = .36, gloss = .65, sheen = .25})
			m.horn = horn(Color(.055, .042, .036), Color(.50, .36, .20), .42)
			m.web = other("web", {tone = Color(.33, .135, .065), thru = Color(.80, .45, .22), vein = Color(.07, .05, .035), film = 1.0})
			m.eye = other("eye", {iris = Color(.16, .78, .62), glow = .5})
		"ai":                                 # екінші балапан: ай түстес інжу қабыршақ, ойығы түнгі көк, көзі алтын
			m.skin = hide({tone = Color(.40, .46, .53), under = Color(.74, .74, .72), accent = Color(.15, .22, .36), worn = Color(.86, .88, .90), deep = Color(.02, .035, .075), grain = .80, wear = .6, rough = .34, gloss = .7, sheen = .45})
			m.horn = horn(Color(.11, .12, .16), Color(.62, .62, .66), .40)
			m.web = other("web", {tone = Color(.24, .31, .44), thru = Color(.58, .76, 1.0), vein = Color(.06, .08, .14), film = 1.0})
			m.eye = other("eye", {iris = Color(.95, .66, .18), glow = .5})
		"ulan":                               # қарт: көнерген нефрит түсті, жиегі күмістей мүжілген
			m.skin = hide({tone = Color(.20, .30, .27), under = Color(.46, .46, .38), accent = Color(.09, .27, .25), worn = Color(.62, .68, .64), deep = Color(.018, .03, .028), grain = .95, wear = .7, rough = .52, sheen = .15})
			m.horn = horn(Color(.10, .085, .07), Color(.52, .47, .38), .58)
			m.web = other("web", {tone = Color(.20, .25, .21), thru = Color(.62, .85, .62), vein = Color(.05, .10, .09), film = 1.0, torn = 1.0})
			m.mane = jal(Color(.66, .67, .64))
	return m

## Балапан: сол айдаһардың түсі, бірақ терісі жұмсақ, қабыршағы дөңгелек, қанаты жұқа
static func bala(k: String) -> Dictionary:
	var m := drake(k)
	var soft := {grain = 1.5, wear = .30, rough = .50, gloss = .45, fold = .5, sheen = .35, bump = .8}
	for q in soft:
		m.skin.set_shader_parameter(q, soft[q])
	m.web.set_shader_parameter("torn", 0.0)
	m.eye.set_shader_parameter("slit", .30)
	return m

## Жау виверн: шаңға оранған тот түсті терісі, жыртық қанаты. Басшысының қабыршағының арасынан от көрінеді.
static func jau(boss: bool) -> Dictionary:
	var m := wyrm("wyvern")
	m.eye = other("eye", {iris = Color(1.0, .55, .10) if boss else Color(.95, .80, .18), glow = 1.3 if boss else .8})
	var p := {tone = Color(.155, .072, .050), under = Color(.40, .27, .18), accent = Color(.052, .036, .036), worn = Color(.46, .27, .17), deep = Color(.014, .007, .006), grain = .85, wear = .70, rough = .56, gloss = .45, sheen = .18, fold = .6, dust = Color(.30, .21, .14), dusty = .35}
	if boss:
		p.merge({tone = Color(.062, .038, .038), under = Color(.24, .085, .045), accent = Color(.022, .016, .018), worn = Color(.30, .13, .085), rough = .46, hot = Vector3(2.6, .38, .03), dusty = .1}, true)
	m.skin = hide(p)
	m.horn = horn(Color(.055, .045, .040), Color(.46, .38, .28) if not boss else Color(.44, .28, .18), .5)
	m.web = other("web", {tone = Color(.20, .070, .046) if not boss else Color(.13, .032, .024), thru = Color(1.0, .40, .16) if not boss else Color(1.0, .24, .05), vein = Color(.05, .014, .010), film = 1.0, torn = .85})
	return m

static func hide(p: Dictionary) -> ShaderMaterial:
	p.pic = load("res://world/data/qabyr.webp")
	return other("hide", p)

## Мүйіз: түбі a, ұшы b, жылдық сақинасы бар
static func horn(a: Color, b: Color, rough: float) -> ShaderMaterial:
	return skin({tone = a, under = b, accent = a * 1.6, layer = 1.0, size_a = 1.0, size_b = .3, bump = .55, rough = rough, horn = 1.0, ring = 34.0})

## Айдаһардың жалы мен сақалы: Q_.locks тасмалары, суреті ақ, түсін осы жерден аламыз
static func jal(c: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://world/hair.gdshader")
	m.set_shader_parameter("pic", load("res://world/data/jal.webp"))
	m.set_shader_parameter("tint", c)
	m.set_shader_parameter("shine", 1.0)
	m.set_shader_parameter("rough", .5)
	return m

static func eren() -> Dictionary:
	return {cloth = skin({tone = Color(.17, .145, .12), under = Color(.17, .145, .12), accent = Color(.14, .115, .095), layer = 2.0, size_a = .35, size_b = .9, rough = .95, gloss = .15}),
		leather = skin({tone = Color(.13, .075, .042), under = Color(.13, .075, .042), accent = Color(.07, .04, .025), layer = 3.0, size_a = .30, size_b = .11, bump = .6, rough = .62}),
		face = skin({tone = Color(.50, .33, .24), under = Color(.50, .33, .24), accent = Color(.42, .24, .17), layer = 3.0, size_a = .10, size_b = .04, bump = .25, rough = .55, eye = Vector3(.031, 1.692, -.088), eye_r = .0115}),
		hair = skin({tone = Color(.33, .32, .31), under = Color(.33, .32, .31), accent = Color(.18, .17, .17), layer = 1.0, size_a = .12, size_b = .05, rough = .8}),
		cape = other("cape", {tone = Color(.26, .28, .29), lining = Color(.38, .15, .10)})}

## MakeHuman денесі (tools/world/people.py): материалдары мен суреттері people.json ішінде
static func person(who: String) -> Dictionary:
	var o := {}
	var d: Dictionary = WMesh.info("people")[who].mats
	for k in d:
		var q: Dictionary = d[k]
		var p := {pic = load("res://world/data/people/%s.webp" % q.t), kind = ["skin", "cloth", "hair", "eye", "mouth", "plate"].find(q.k), rough = q.r}
		if q.has("m"):
			p.metal = q.m
		if q.has("g"):
			p.shine = float(q.g)
		if q.has("e"):
			p.etch = load("res://world/data/people/%s.webp" % q.e)
			p.etched = 1.0
		if q.has("v"):
			p.vivid = q.v
		if q.has("c"):
			p.tint = Vector3(q.c[0], q.c[1], q.c[2])
		if q.has("n"):
			p.relief = load("res://world/data/people/%s.webp" % q.get("nf", q.t + "_n"))
			p.bump = 1.0
		o[k] = other("hair" if q.k == "hair" else "person", p)
	return o

static func beast(k: String) -> Dictionary:
	if k == "pyraq":
		var hair := func(root: Color, tint: Color) -> Material: return other("mane", {pic = load("res://world/data/atjal.webp"), root = root, tint = tint, some = 0.0})
		var wing := {tone = Color(.068, .068, .080), tip = Color(.036, .036, .046), bar = Color(.105, .108, .132), gloss = .35}          # қара қанат, тақтатас жылтыры
		return {coat = other("coat", {form = load("res://world/data/at_n.webp"), dye = load("res://world/data/at_c.webp"), eye = Vector3(0.1150, 2.3099, -1.2597), eye_r = 0.039}),
			feather = other("feather", wing.merged({when = 0.0})), folded = other("feather", wing.merged({when = 1.0})), ruff = other("feather", {when = 2.0, tone = Color(.085, .083, .095), tip = Color(.050, .050, .060), bar = Color(.105, .108, .130), gloss = .15, fleck = .025}),          # түбінде санаулы ақ мамық: сюжеттегі ақ қауырсын
			mane = hair.call(Color(.028, .027, .030), Color(.046, .044, .050)), shash = hair.call(Color(.028, .027, .030), Color(.044, .042, .046))}
	if k == "bird":
		return {hide = skin({tone = Color(.17, .13, .10), under = Color(.17, .13, .10), accent = Color(.28, .20, .13), layer = 1.0, size_a = .5, size_b = .2, rough = .8, eye = Vector3(.088, .195, -.97), eye_r = .024}), beak = skin({tone = Color(.62, .46, .16), under = Color(.62, .46, .16), accent = Color(.22, .17, .12), layer = 3.0, size_a = .5, bump = .2, rough = .4}),
			feather = other("feather", {tone = Color(.19, .14, .10), tip = Color(.06, .05, .045), bar = Color(.34, .25, .16)})}
	return {hide = skin({tone = Color(.23, .17, .11), under = Color(.46, .32, .18), accent = Color(.16, .12, .08), layer = 1.0, size_a = .6, size_b = .22, bump = .7, rough = .85, eye = Vector3(.135, 2.155, -1.30), eye_r = .034}), beak = skin({tone = Color(.60, .45, .18), under = Color(.60, .45, .18), accent = Color(.2, .16, .12), layer = 3.0, size_a = .5, bump = .2, rough = .4}),
		feather = other("feather", {when = 0.0, tone = Color(.27, .20, .13), tip = Color(.08, .065, .055), bar = Color(.44, .33, .21)}), folded = other("feather", {when = 1.0, tone = Color(.27, .20, .13), tip = Color(.08, .065, .055), bar = Color(.44, .33, .21)}), ruff = other("feather", {when = 2.0, tone = Color(.25, .185, .12), tip = Color(.10, .08, .065), bar = Color(.50, .40, .27)}), horn = skin({tone = Color(.05, .045, .04), under = Color(.22, .19, .15), accent = Color(.1, .09, .08), layer = 1.0, rough = .5, horn = 1.0})}

static func qyrau() -> Dictionary:
	var m := eren()
	m.cloth = skin({tone = Color(.13, .19, .29), under = Color(.13, .19, .29), accent = Color(.10, .14, .22), layer = 2.0, size_a = .35, size_b = .9, rough = .95, gloss = .15})
	m.leather = skin({tone = Color(.20, .16, .14), under = Color(.20, .16, .14), accent = Color(.12, .10, .09), layer = 3.0, size_a = .30, size_b = .11, bump = .6, rough = .62})
	m.face = skin({tone = Color(.62, .46, .38), under = Color(.62, .46, .38), accent = Color(.56, .36, .30), layer = 3.0, size_a = .10, size_b = .04, bump = .12, rough = .55, eye = Vector3(.031, 1.692, -.088), eye_r = .0115})
	m.hair = skin({tone = Color(.52, .68, .82), under = Color(.52, .68, .82), accent = Color(.40, .56, .72), layer = 1.0, size_a = .12, size_b = .05, rough = .6})
	m.cape = other("cape", {tone = Color(.62, .66, .70), lining = Color(.30, .36, .44)})
	return m

## Жер аңдары мен құбыжықтар (world/critter.gd)
static func critter(k: String) -> Dictionary:
	var horn := skin({tone = Color(.05, .045, .04), under = Color(.42, .36, .27), accent = Color(.12, .10, .08), layer = 1.0, size_a = .5, size_b = .2, rough = .45, horn = 1.0})
	var dark := skin({tone = Color(.030, .025, .022), under = Color(.030, .025, .022), accent = Color(.05, .04, .035), layer = 3.0, size_a = .3, size_b = .1, bump = .4, rough = .5})
	match k:
		"sheep":
			return {dark = dark, hide = skin({tone = Color(.70, .63, .50), under = Color(.075, .058, .048), accent = Color(.60, .50, .37), layer = 1.0, size_a = .26, size_b = .11, bump = .8, rough = .95, gloss = .1, eye = Vector3(.060, .938, -.655), eye_r = .014, iris = Vector3(.45, .30, .08)})}
		"deer", "stag":
			return {dark = dark, horn = skin({tone = Color(.34, .25, .16), under = Color(.34, .25, .16), accent = Color(.52, .43, .31), layer = 5.0, size_a = .4, size_b = .15, bump = .5, rough = .6}),
				hide = skin({tone = Color(.46, .28, .145), under = Color(.74, .62, .46), accent = Color(.34, .19, .095), layer = 1.0, size_a = .42, size_b = .16, bump = .4, rough = .8, gloss = .25, eye = Vector3(.060, 1.678, -.868), eye_r = .017, iris = Vector3(.05, .025, .012)})}
		"wolf":
			return {dark = dark, hide = skin({tone = Color(.40, .38, .355), under = Color(.70, .66, .59), accent = Color(.16, .145, .135), layer = 1.0, size_a = .40, size_b = .15, bump = .8, rough = .9, gloss = .2, eye = Vector3(.066, 1.072, -.826), eye_r = .0135, iris = Vector3(.85, .55, .08)})}
		"fox":
			return {dark = dark, hide = skin({tone = Color(.62, .26, .075), under = Color(.80, .72, .62), accent = Color(.42, .12, .03), layer = 1.0, size_a = .30, size_b = .11, bump = .7, rough = .9, gloss = .2, eye = Vector3(.0325, .527, -.406), eye_r = .0075, iris = Vector3(.55, .30, .04)})}
		"owlbear":
			return {horn = horn, dark = dark, eye = _ball(Color(1.0, .50, .04), .5), pupil = _ball(Color(.01, .01, .01), 0.0), beak = skin({tone = Color(.50, .36, .15), under = Color(.50, .36, .15), accent = Color(.16, .12, .09), layer = 3.0, size_a = .4, bump = .2, rough = .35}),
				hide = skin({tone = Color(.29, .175, .095), under = Color(.50, .36, .22), accent = Color(.10, .055, .03), layer = 1.0, size_a = .7, size_b = .26, bump = .9, rough = .92, gloss = .15}),
				feather = other("feather", {tone = Color(.27, .17, .09), tip = Color(.09, .06, .04), bar = Color(.56, .42, .26)})}
		"basilisk":
			return {horn = horn, dark = dark, eye = _ball(Color(.55, 1.0, .15), 2.2), hide = skin({tone = Color(.22, .30, .13), under = Color(.50, .46, .25), accent = Color(.05, .11, .09), layer = 0.0, size_a = 1.0, size_b = .34, bump = 1.1, rough = .48})}
		"hydra":
			return {horn = horn, dark = dark, eye = _ball(Color(1.0, .75, .1), 1.6), hide = skin({tone = Color(.07, .24, .22), under = Color(.42, .44, .28), accent = Color(.14, .06, .14), layer = 0.0, size_a = 1.9, size_b = .55, bump = 1.1, rough = .40})}
		"manticore":
			return {horn = skin({tone = Color(.10, .035, .02), under = Color(.30, .22, .15), accent = Color(.12, .05, .03), layer = 1.0, size_a = .5, size_b = .2, rough = .4, horn = 1.0}), dark = dark, eye = _ball(Color(.80, .55, .12), .25), pupil = _ball(Color(.01, .01, .01), 0.0), web = other("web", {tone = Color(.22, .045, .035), thru = Color(1.0, .25, .10)}),
				limb = skin({tone = Color(.24, .07, .04), under = Color(.24, .07, .04), accent = Color(.10, .03, .025), layer = 3.0, size_a = .7, size_b = .25, bump = .7, rough = .6}),
				mane = other("feather", {tone = Color(.20, .055, .025), bar = Color(.42, .14, .05), hair = 1.0}), hide = skin({tone = Color(.54, .34, .15), under = Color(.58, .38, .26), accent = Color(.36, .16, .05), layer = 1.0, size_a = .5, size_b = .20, bump = .5, rough = .82, gloss = .25})}
	return {}

static func _ball(c: Color, e: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = .08
	if e > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = e
	return m
