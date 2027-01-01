extends SceneTree
## Сапаны түсіретін есепті тексеру: $GODOT --headless -s tests/pace.gd
func _run(p: WPace, fps: float, sec: float, q := 2) -> int:
	var c := 0
	for i in int(sec * fps):
		c += p.feed(1.0 / fps, q)
	return c
func _init() -> void:
	var ok := 0
	var bad := 0
	var t := func(n: String, v: bool) -> void:
		print("дұрыс  " if v else "ҚАТЕ   ", n)
	var r := []
	var p := WPace.new()
	r.append(["алғашқы секундтағы кідіріс сапаны түсірмейді", _run(p, 12, 24) == 0 and p.drop == 0])
	p = WPace.new(); _run(p, 60, 30)
	for i in 400: p.feed(.9 if i % 40 == 0 else 1.0 / 60.0, 2)
	r.append(["сирек кідіріс сапаны түсірмейді", p.drop == 0])
	p = WPace.new(); _run(p, 60, 30); _run(p, 25, 20)
	r.append(["ұзақ баяулық бір саты түсіреді, Орташадан төмен түсірмейді", p.drop == 1])
	_run(p, 60, 60)
	r.append(["жеңілдесе, қайтады", p.drop == 0])
	_run(p, 25, 10); _run(p, 60, 120)
	r.append(["қайтару көтермесе, жиі тырыспайды", p.drop == 1])
	p = WPace.new(); _run(p, 60, 30); _run(p, 12, 60)
	r.append(["өте баяу болса, ең төменге түседі", p.drop == 2])
	for q in r:
		t.call(q[0], q[1])
		if q[1]: ok += 1
		else: bad += 1
	print("нәтиже: %d дұрыс, %d қате" % [ok, bad])
	quit(0 if bad == 0 else 1)
