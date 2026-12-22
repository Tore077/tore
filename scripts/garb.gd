class_name Garb
## Қазақ киімі: тымақ, үлбір жаға, шапан. Ерен де, ауыл адамдары да осыны киеді.

static func fur(c := Color("7c6350")) -> ShaderMaterial:
	return Kit.rock(c, c.darkened(0.55), 0.25, 3.2, 0.05)

static func hat(rig: Rig, cloth: Material, f: Material, flaps := true) -> void:
	var head := rig.hold("Head")
	Kit.part(head, Kit.lump(0.125, 0.1, 2), cloth, Vector3(0, 0.21, -0.01), Vector3.ZERO, Vector3(1.0, 0.85, 1.08))
	for i in 11:
		var a := TAU * i / 11.0
		Kit.part(head, Kit.lump(0.05, 0.5, i, 10), f, Vector3(sin(a) * 0.118, 0.172 + cos(a) * 0.022, cos(a) * 0.128 - 0.01), Vector3.ZERO, Vector3(1.1, 0.95, 1.1))
	if flaps:
		for s in [-1, 1]:
			Kit.part(head, Kit.lump(0.06, 0.4, 5 + s, 12), f, Vector3(0.118 * s, 0.07, -0.02), Vector3(0, 0, 8 * s), Vector3(0.5, 1.75, 1.0))
		Kit.part(head, Kit.lump(0.09, 0.35, 9, 12), f, Vector3(0, 0.06, -0.12), Vector3.ZERO, Vector3(1.15, 1.35, 0.5))

static func collar(rig: Rig, f: Material) -> void:
	var chest := rig.hold("Chest")
	for i in 13:
		var a := TAU * i / 13.0
		Kit.part(chest, Kit.lump(0.075, 0.5, i + 20, 10), f, Vector3(sin(a) * 0.15, 0.17 - cos(a) * 0.035, cos(a) * 0.115 - 0.02), Vector3.ZERO, Vector3(1.15, 0.85, 1.0))

static func coat(rig: Rig, cloth: Material, trim: Material, belt: Material, tall := 0.66, open := 0.5) -> Array:
	var hips := rig.hold("Hips")
	Kit.part(hips, Kit.cone(0.172, 0.178, 0.085, 16), belt, Vector3(0, 0.1, 0), Vector3.ZERO, Vector3(1, 1, 0.8))
	Kit.part(hips, Kit.box(0.085, 0.075, 0.03), trim, Vector3(0, 0.1, 0.145))
	var out := Kit.drape(hips, 10, 0.155, 0.32, tall, cloth, trim, open)
	for c in out:
		c.position.y = 0.1
	return out

static func sway(coat_parts: Array, sp: float, time: float, k: float) -> void:
	for i in coat_parts.size():
		var c: Node3D = coat_parts[i]
		var behind := -cos(c.rotation.y)
		c.rotation.x = lerpf(c.rotation.x, -0.05 - minf(sp * 0.075, 0.5) * (0.35 + 0.65 * maxf(behind, 0)) + sin(time * (3.0 + sp * 1.6) + i * 1.3) * (0.03 + sp * 0.014), k)
