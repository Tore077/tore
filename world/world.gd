extends Node3D
## Соңғы айдаһар: картадағы әлем.
var ground := WGround.new()
var water := WWater.new()
var day := WDay.new()
var flora := WFlora.new()
var cover := WCover.new()
var me := WPlayer.new()
var cam := Camera3D.new()
var data: Dictionary
var args := {}

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	data = JSON.parse_string(FileAccess.get_file_as_string("res://world/data/world.json"))
	add_child(ground)
	ground.setup()
	add_child(water)
	water.setup(ground, data)
	add_child(day)
	day.setup()
	add_child(flora)
	flora.setup(ground)
	add_child(cover)
	cover.setup(ground)
	cam.near = 0.3
	cam.far = 42000.0
	cam.fov = 62.0
	add_child(cam)
	cam.make_current()
	add_child(me)
	me.setup(ground, cam)
	me.place(10630.0, 700.0, 160.0, 0.6)
	if args.has("shots"):
		_shots()

func _process(dt: float) -> void:
	day.apply(dt)
	if not args.has("shots"):
		me.tick(dt)
	ground.draw(cam)
	water.follow(cam)
	var p := cam.global_position
	var l := ground.land(p.x, p.z)
	flora.follow(p, 400 if args.has("shots") else 5)
	cover.follow(cam, data.rid[l - 1] if l else "", 9.0 if args.has("shots") else dt, day.night())

## Сынақ: --shots=аты:x,z,биіктік,бағыт,еңіс,сағат;... --out=қалта (x,z карта бірлігімен, биіктік жерден, м)
func _shots() -> void:
	day.env.sky.process_mode = Sky.PROCESS_MODE_REALTIME
	var out: String = args.get("out", "/tmp/shots")
	DirAccess.make_dir_recursive_absolute(out)
	for s in args.shots.split(";"):
		var nm: String = s.get_slice(":", 0)
		var v: PackedFloat64Array = s.get_slice(":", 1).split_floats(",")
		var x := v[0] * 10.0 - 16500.0
		var z := v[1] * 10.0 - 8000.0
		cam.global_position = Vector3(x, maxf(ground.height(x, z), 0.0) + v[2], z)
		cam.rotation_degrees = Vector3(v[4], -v[3], 0)
		day.hour = v[5]
		me.visible = v.size() > 6
		if v.size() > 6:                    # 7-сан: айдаһардың қалпы (1 ұшу, 2 жерде, 3 жаяу Ерен)
			_pose(int(v[6]), v[7] if v.size() > 7 else 0.0)
		var t := Time.get_ticks_msec()
		for i in int(args.get("frames", "6")):
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, nm])
		print("сурет ", nm, " жер бөлігі ", ground.drawn, " ", Time.get_ticks_msec() - t, " мс")
	get_tree().quit()

func _pose(kind: int, ph: float) -> void:
	var f := -cam.global_basis.z
	var p := cam.global_position + f * (19.0 if kind == 1 else 13.0 if kind == 2 else 4.2)
	var d := me.dragon
	d.yaw = cam.rotation.y + (deg_to_rad(ph) if kind > 1 else 0.0)
	d.phase = ph
	me.eren.visible = true
	if kind == 1:
		d.global_position = p - Vector3(0, 3.5, 0)
		d.speed = 45.0
		d.flap = 1.0
		d.bank = .35
		d.body.rotation = Vector3(.05, 0, .35)
		d.rotation = Vector3(0, d.yaw, 0)
		for i in 3:
			d._pose_fly(1.0 if i == 0 else 0.0)
		d.phase = ph
		d._pose_fly(0.0)
		d.rig.flush(1.0)
		me.eren.ride(1.0, d)
		me.eren.rig.flush(1.0)
	elif kind == 2:
		d.global_position = Vector3(p.x, ground.height(p.x, p.z) + 2.42, p.z)
		for i in 60:
			d.ground_step(.1, Vector3.ZERO, false)
		me.eren.ride(1.0, d)
		me.eren.rig.flush(1.0)
	else:
		me.eren.global_position = Vector3(p.x, ground.height(p.x, p.z), p.z)
		me.eren.yaw = d.yaw
		me.eren.vel = Vector3(-sin(d.yaw), 0, -cos(d.yaw)) * 5.8
		for i in 9:
			me.eren.foot(.03, me.eren.vel.normalized(), true, false, -99.0)
		me.eren.rig.flush(1.0)
