extends Node
## Кез келген жерді, сағатты және кейіпкерді суретке түсіреді (дизайнды тексеруге).
## godot --path . res://tests/look.tscn -- --out=ҚАЛТА --set=faces|world|folk
var m
func arg(n: String, d := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % n): return a.get_slice("=", 1)
	return d
func snap(n: String) -> void:
	for i in 7: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [arg("out"), n])
	print("LOOK ", n)
func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	m = load("res://main.tscn").instantiate()
	m.save = {name = "Шоқ"}
	add_child(m)
	m.opts.high = arg("high") == "1"
	for i in 4: await get_tree().process_frame
	m.in_menu = false
	m.ui.options = 0
	for c in m.ui.root.get_children():
		if c != m.ui.hud and c != m.ui.veil: c.hide()
	m.place("valley")
	m.apply_opts()
	m.ui.veil.hide()
	m.dragon.follow = false
	m.wolf.show(); m.boss.show(); m.boss.state = "sleep"
	if arg("set") == "talks":
		m.boss.hide(); m.wolf.hide(); m.control = true
		for it in [["Күнсұлу", 9.0], ["Сапар", 19.5], ["Сәулен", 22.0], ["Тоқпақ", 10.0], ["Ерке", 9.0], ["Бәйтөре", 19.5]]:
			m.clock = it[1]; m.daylight()
			for q in m.life.souls: q.global_position = m.world.on(q.task(m.clock)[1])
			var q: Life.Soul = m.actor(it[0])
			for i in 20: await get_tree().process_frame
			var side := Vector3(1.6, 0, 0.6)
			m.put(m.hero, q.global_position + side, q.global_position); m.put(m.dragon, q.global_position + side * 1.7 + Vector3(0, 0, 1), q.global_position)
			m.life.partner = q
			for i in 25: await get_tree().process_frame
			m.say([Story.TALK[q.lines][0][0]])
			for i in 45: await get_tree().process_frame
			m.ui.advance()
			RenderingServer.render_loop_enabled = true
			await snap("t_" + q.lines)
			RenderingServer.render_loop_enabled = false
			m.ui.advance()
			await get_tree().process_frame
		get_tree().quit()
		return
	var A := Valley.ARENA
	for it in get("SET_" + arg("set", "world")):
		m.clock = it[1]
		m.daylight()
		var c: Vector3 = m.world.on(it[2])
		for s in m.life.souls: s.global_position = m.world.on(s.task(m.clock)[1])
		if it.size() > 5:
			m.put(m.hero, c, c + Vector3(-0.4, 0, 1)); m.put(m.dragon, c + Vector3(1.3, 0, 0.3), c + Vector3(0.9, 0, 5)); m.dragon.look = m.cam
			m.put(m.boss, c + Vector3(-1.6, 0, -0.4), c + Vector3(-1.6, 0, 5)); m.put(m.wolf, c + Vector3(3.2, 0, -0.6), c + Vector3(1.6, 0, 5)); m.wolf.goal = m.wolf.global_position
		else:
			m.put(m.hero, Valley.START, c)
			m.boss.global_position.y = -50; m.boss.hide(); m.wolf.global_position.y = -50
		m.cine = {pos = m.world.camera(c + it[3]), look = c + it[4], fov = it[5] if it.size() == 6 and it[5] is float else 55.0}
		m.cam.global_position = m.cine.pos + Vector3(0, 100, 0)
		for i in 40: await get_tree().process_frame
		RenderingServer.render_loop_enabled = true
		await snap(it[0])
		RenderingServer.render_loop_enabled = false
	get_tree().quit()
const SET_faces := [["line", 9.0, Vector3(4, 0, 40), Vector3(0.6, 1.3, 5.4), Vector3(0.6, 0.95, 0), 42.0], ["close_hero", 7.0, Vector3(4, 0, 40), Vector3(-0.5, 1.6, 1.9), Vector3(0, 1.45, 0), 42.0], ["close_dragon", 9.0, Vector3(4, 0, 40), Vector3(0.7, 0.9, 2.4), Vector3(1.3, 0.55, 0.3), 42.0], ["close_boss", 23.0, Vector3(4, 0, 40), Vector3(-1.2, 1.8, 2.2), Vector3(-1.6, 1.5, -0.4), 46.0]]
const SET_world := [["auyl_eve", 19.0, Valley.AUYL, Vector3(-9, 5.0, -13), Vector3(1, 1.0, 1)], ["view_day", 9.0, Valley.START, Vector3(0, 9, 4), Vector3(0, 4, -40)], ["grove_night", 23.5, Valley.GROVE, Vector3(5, 3.0, 12), Vector3(0, 2.6, 0)], ["smith_dawn", 6.9, Valley.SMITH, Vector3(-4, 2.4, 7.5), Vector3(1, 1.0, -1)]]
const SET_more := [["gate_night", 22.0, Valley.GATE, Vector3(2, 2.0, 14), Vector3(0, 4.5, 0)], ["lake_dusk", 18.2, Valley.LAKE, Vector3(-22, 4.0, 8), Vector3(0, 3, 0)], ["camp_night", 21.5, Valley.CAMP, Vector3(13, 4.5, 6), Vector3(0, 1.2, 0)], ["giant_day", 10.0, Valley.HAND, Vector3(14, 4.0, 8), Vector3(-20, 15, -4)]]
const SET_drakes := [["d_ice", 21.0, Valley.NESTS.ice, Vector3(4.5, 1.8, 6.5), Vector3(0, 1.5, 0)], ["d_stone", 10.0, Valley.NESTS.stone, Vector3(-5, 1.9, 7.5), Vector3(0, 1.9, 0)], ["d_wood", 9.0, Valley.NESTS.wood, Vector3(3.5, 1.5, 5.0), Vector3(0, 1.1, 0)], ["arena", 22.0, Valley.ARENA, Vector3(0, 3.5, 13), Vector3(0, 2.0, -6)]]
