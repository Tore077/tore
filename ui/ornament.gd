class_name Ornament
## Қошқар мүйіз өрнегі: бәрі таза сызықпен салынады.

# Оң жақ мүйіз (бірлік өлшемде), сол жағы айнадай көшіріледі.
const HORN := [
	Vector2(0.07, 0.62), Vector2(0.07, 0.25), Vector2(0.02, -0.05), Vector2(0.1, -0.28),
	Vector2(0.28, -0.72), Vector2(0.86, -0.68), Vector2(1.02, -0.2),
	Vector2(1.18, 0.28), Vector2(0.82, 0.62), Vector2(0.54, 0.46),
	Vector2(0.28, 0.3), Vector2(0.34, -0.1), Vector2(0.62, -0.1),
	Vector2(0.84, -0.1), Vector2(0.86, 0.22), Vector2(0.66, 0.2),
]

static func curve(pts: Array, steps := 14) -> PackedVector2Array:
	var out := PackedVector2Array([pts[0]])
	for s in range(0, pts.size() - 1, 3):
		for i in range(1, steps + 1):
			out.append((pts[s] as Vector2).bezier_interpolate(pts[s + 1], pts[s + 2], pts[s + 3], float(i) / steps))
	return out

## Қос мүйіз: p — ортасы, r — жарты ені, angle — бұрылуы (0 = мүйіз жоғары қарайды).
static func horn(c: CanvasItem, p: Vector2, r: float, col: Color, width := 1.6, angle := 0.0) -> void:
	var half := curve(HORN)
	for side in [1.0, -1.0]:
		var xf := Transform2D(angle, p) * Transform2D(Vector2(r * side, 0), Vector2(0, r), Vector2.ZERO)
		c.draw_polyline(xf * half, col, width, true)

static func diamond(c: CanvasItem, p: Vector2, r: float, col: Color, filled := true, width := 1.4) -> void:
	var pts := PackedVector2Array([p + Vector2(0, -r), p + Vector2(r, 0), p + Vector2(0, r), p + Vector2(-r, 0)])
	if filled:
		c.draw_colored_polygon(pts, col)
	pts.append(pts[0])
	c.draw_polyline(pts, col, 1.0 if filled else width, true)

## Шетіне қарай сөнетін сызық.
static func fade_line(c: CanvasItem, a: Vector2, b: Vector2, col: Color, width := 1.4) -> void:
	c.draw_polyline_colors(PackedVector2Array([a, a.lerp(b, 0.45), b]),
		PackedColorArray([col, Color(col, col.a * 0.7), Color(col, 0.0)]), width, true)

## Бөлгіш: ортада мүйіз, екі жаққа сөнетін сызық.
static func divider(c: CanvasItem, p: Vector2, half: float, col: Color, r := 15.0) -> void:
	horn(c, p, r, col, 1.6)
	for s in [-1.0, 1.0]:
		diamond(c, p + Vector2(s * (r * 1.45), r * 0.2), 2.6, col)
		fade_line(c, p + Vector2(s * (r * 1.8), r * 0.2), p + Vector2(s * half, r * 0.2), col)

static func flame(p: Vector2, r: float) -> PackedVector2Array:
	var pts := curve([Vector2(0, -1),
		Vector2(0.1, -0.55), Vector2(0.68, -0.3), Vector2(0.68, 0.3),
		Vector2(0.68, 0.74), Vector2(0.36, 1), Vector2(0, 1),
		Vector2(-0.36, 1), Vector2(-0.68, 0.74), Vector2(-0.68, 0.32),
		Vector2(-0.68, 0.02), Vector2(-0.52, -0.2), Vector2(-0.38, -0.36),
		Vector2(-0.36, -0.08), Vector2(-0.24, 0.04), Vector2(-0.1, 0.08),
		Vector2(-0.3, -0.3), Vector2(-0.12, -0.72), Vector2(0, -1)], 8)
	pts.remove_at(pts.size() - 1)
	return Transform2D(Vector2(r, 0), Vector2(0, r), p) * pts
