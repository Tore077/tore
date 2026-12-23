extends SceneTree
## Жайлауда ойыншы тұрып қалатын жер бар ма: әр басталу нүктесінен мақсатқа жол бар-жоғын,
## жолға жақын жерде шыға алмайтын «қақпан» жоқ екенін тексереді.
## godot --headless --path . -s tests/walk.gd
class G extends Node3D:
	var time := 0.0
	var hero = null
	var cam := Camera3D.new()
	var env := Environment.new()
	var moon := DirectionalLight3D.new()
	var speaking = null
const C := 0.5
var w
func flood(from: Vector3) -> Dictionary:
	var seen := {}
	var q := [Vector2i(roundi(from.x / C), roundi(from.z / C))]
	seen[q[0]] = true
	while q.size():
		var c: Vector2i = q.pop_back()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if not seen.has(n) and w.clear_at(Vector3(n.x * C, 0, n.y * C)):
				seen[n] = true
				q.append(n)
	return seen
func _initialize() -> void:
	var g := G.new()
	root.add_child(g)
	g.add_child(g.moon)
	g.add_child(g.cam)
	w = Jaylau.new(g)
	root.add_child(w)
	var bad := 0
	var lake := flood(Jaylau.START)
	for it in [["көл -> есік", lake, Jaylau.DOOR + Vector3(-1, 0, 0)], ["көл -> үңгір", lake, Jaylau.MOUTH + Vector3(0, 0, -1)],
		["шатқал -> шығу", flood(Jaylau.GORGE[0] + Vector3(1, 0, 7)), Vector3(10, 0, -214)], ["шатқалдан -> пырақ", flood(Vector3(11, 0, -224)), Jaylau.MEADOW]]:
		var ok: bool = it[1].has(Vector2i(roundi(it[2].x / C), roundi(it[2].z / C)))
		print("PASS " if ok else "FAIL ", it[0])
		bad += 0 if ok else 1
	# Қақпан: тұруға болады, бірақ одан жолға шыға алмайсың
	var traps := 0
	for x in range(-180, 180):
		for z in range(-130, 190):
			var p := Vector3(x * C, 0, z * C)
			if w.clear_at(p) and not lake.has(Vector2i(x, z)):
				traps += 1
				if w._trail(p.x, p.z) < 9.0 and traps % 7 == 1:
					print("  қақпан ", p, " биіктік %.1f" % w.ground(p.x, p.z))
	print("қақпан ұяшықтар: ", traps)
	if "--map" in OS.get_cmdline_user_args():
		for z in range(60, 8, -1):
			var l := "%5.1f " % (z * C)
			for x in range(60, 120):
				l += ("." if lake.has(Vector2i(x, z)) else "o") if w.clear_at(Vector3(x * C, 0, z * C)) else "#"
			print(l)
	quit(1 if bad else 0)
