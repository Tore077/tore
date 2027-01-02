extends SceneTree
## Екі бөліктің арасындағы жол: әлем -> сюжет -> әлем. godot --headless --fixed-fps 30 --path . -s tests/links.gd -- --windowed
func _init() -> void:
	run.call_deferred()

func until(f: Callable, n := 2000) -> bool:
	for i in n:
		await process_frame
		if f.call():
			return true
	return false

func scene_is(path: String) -> bool:
	return current_scene != null and current_scene.scene_file_path == path

func run() -> void:
	var bad := 0
	change_scene_to_file("res://world/world.tscn")
	for i in 2:
		var a: bool = await until(func(): return scene_is("res://world/world.tscn") and current_scene.ready_ and current_scene.ui.state == "menu")
		print("ДҰРЫС" if a else "ҚАТЕ", " әлемнің мәзірі ашылды")
		current_scene.to_story()
		var b: bool = await until(func(): return scene_is("res://main.tscn") and current_scene.ui.options > 0)
		print("ДҰРЫС" if b else "ҚАТЕ", " сюжеттің мәзірі ашылды, таңдау саны ", current_scene.ui.options)
		var q: bool = root.scaling_3d_scale == 1.0 or not current_scene.opts.high
		print("ДҰРЫС" if q and root.positional_shadow_atlas_size == 2048 else "ҚАТЕ", " графика баптауы қалпына келді")
		if not (a and b and q):
			bad += 1
		current_scene.ui.choose(current_scene.ui.options - 2)        # «Ашық әлемге қайту»
	var c: bool = await until(func(): return scene_is("res://world/world.tscn") and current_scene.ready_ and current_scene.ui.state == "menu")
	print("ДҰРЫС" if c else "ҚАТЕ", " әлемге қайтты")
	quit(1 if bad or not c else 0)
