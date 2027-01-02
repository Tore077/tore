extends "res://world/world.gd"
## Аңдардың орналасуын басып шығарады, суретке түсіреді:
## godot --path . res://tests/herds.tscn -- --shots= --out=/tmp/herds --pic=sheep:tylsym,owlbear:qus
func _shots() -> void:
	var c := {}
	var total := 0
	for h in wild.herds:
		var id: String = data.rid[ground.land(h.at.x, h.at.z) - 1] if ground.land(h.at.x, h.at.z) else "?"
		c[id + " " + h.k] = c.get(id + " " + h.k, 0) + 1
		total += h.n
	print("үйір ", wild.herds.size(), ", аң ", total, "\n", c)
	me.dragon.put(Vector3(0, 1400, 0), 0.0, 0.0)
	me.eren.visible = false
	DirAccess.make_dir_recursive_absolute(args.get("out", "/tmp/herds"))
	for q in args.get("pic", "").split(",", false):
		var k: String = q.get_slice(":", 0)
		for h in wild.herds:
			if h.k == k and data.rid[ground.land(h.at.x, h.at.z) - 1] == q.get_slice(":", 1):
				wild._n = 0
				for i in 60:
					wild.follow(h.at, .05, Vector3(1e6, 0, 0), false)
				var a: WCritter = h.live[0]
				var f := -a.basis.z
				var s: float = {sheep = 7.0, deer = 9.0, stag = 6.0, fox = 3.2, wolf = 6.0, owlbear = 7.0, basilisk = 7.5, hydra = 15.0, manticore = 7.5}[k]
				var p := a.position + (f * .8 + f.cross(Vector3.UP) * .75).normalized() * s
				p.y = maxf(ground.height(p.x, p.z) + s * .13 + .7, a.position.y - 2.0)
				for i in 50:
					wild.follow(p, .03, p, false)
				cam.global_position = p
				cam.look_at(a.position + Vector3(0, float(a.k.leg) * a.size * (1.0 if k != "hydra" else 1.5), 0))
				cam.fov = 55
				day.hour = 9.5
				land = q.get_slice(":", 1)
				for i in 4:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [args.get("out", "/tmp/herds"), k, land])
				print("сурет ", k, " ", land, " ", h.at)
				break
	get_tree().quit()
