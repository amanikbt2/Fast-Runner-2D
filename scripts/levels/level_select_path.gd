extends Control

const DESIGN_SIZE := Vector2(1280.0, 720.0)
const ROUTE := [
	Vector2(205, 540), Vector2(300, 520), Vector2(390, 548),
	Vector2(485, 520), Vector2(570, 477), Vector2(662, 430),
	Vector2(760, 447), Vector2(855, 484), Vector2(952, 468),
	Vector2(1040, 417), Vector2(1120, 376)
]

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()

func _draw() -> void:
	var scale := Vector2(size.x / DESIGN_SIZE.x, size.y / DESIGN_SIZE.y)
	var points := PackedVector2Array()
	for point in ROUTE:
		points.append(point * scale)
	draw_polyline(points, Color("#39272c", 0.94), 34.0 * scale.y, true)
	draw_polyline(points, Color("#b88961"), 23.0 * scale.y, true)
	draw_polyline(points, Color("#f4c78d", 0.8), 3.0 * scale.y, true)
