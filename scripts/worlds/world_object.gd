extends Area2D
class_name WorldObject

signal touched(object: WorldObject, actor: Node2D)
var kind: String = "coin"
var size: float = 16.0
var tint: Color = Color("#ffd34e")
var phase: float = 0.0
var active: bool = true
var patrol_left: float = 0.0
var patrol_right: float = 0.0
var patrol_speed: float = 80.0
var direction: float = -1.0
var base_y: float = 0.0

func configure(object_kind: String, radius: float = 15.0) -> void:
	kind = object_kind
	size = radius
	monitoring = true
	var collision := CollisionShape2D.new()
	if kind == "fire_hazard":
		# Keep damage inside the visible flame so the player must visibly touch it.
		var flame_core := RectangleShape2D.new()
		flame_core.size = Vector2(size * 0.6, size * 0.9)
		collision.shape = flame_core
		collision.position.y = -size * 0.35
	else:
		var shape := CircleShape2D.new()
		shape.radius = size
		collision.shape = shape
	add_child(collision)
	queue_redraw()

func _ready() -> void:
	add_to_group("world_objects")
	base_y = position.y
	body_entered.connect(_on_body_entered)

func _process(delta: float) -> void:
	phase += delta
	if kind == "enemy" or kind == "fire_enemy":
		position.x += direction * patrol_speed * delta
		if position.x < patrol_left or position.x > patrol_right:
			direction *= -1.0
		position.x = clampf(position.x, patrol_left, patrol_right)
		position.y = base_y + sin(phase * 4.0) * 3.0
	elif kind == "rockfall_hazard":
		position.y = base_y + maxf(0.0, sin(phase * 1.7)) * 18.0
	elif kind == "fire_hazard":
		position.y = base_y + sin(phase * 7.0) * 4.0
	else:
		position.y = base_y + sin(phase * 2.5) * 4.0
	queue_redraw()

func _on_body_entered(body: Node2D) -> void:
	if active and body is RunnerPlayer:
		touched.emit(self, body)

func consume() -> void:
	active = false
	set_deferred("monitoring", false)
	visible = false
	queue_free()

func _draw() -> void:
	match kind:
		"coin":
			draw_circle(Vector2.ZERO, size, Color("#ffab27"))
			draw_circle(Vector2.ZERO, size * 0.75, Color("#ffd34e"))
			draw_line(Vector2(-3, -8), Vector2(-3, 8), Color("#fff2a6"), 3.0)
		"crystal":
			var diamond := PackedVector2Array([Vector2(0, -size), Vector2(size * 0.7, 0), Vector2(0, size), Vector2(-size * 0.7, 0)])
			draw_colored_polygon(diamond, Color("#65e8e8"))
			draw_line(Vector2(0, -size + 3), Vector2(0, size - 3), Color("#d4ffff"), 2.0)
		"shield", "speed", "magnet":
			var fill := Color("#59dce5") if kind == "shield" else (Color("#ff9d37") if kind == "speed" else Color("#dc70ff"))
			draw_circle(Vector2.ZERO, size, fill)
			draw_arc(Vector2.ZERO, size, 0.0, TAU, 24, Color.WHITE, 3.0)
			draw_string(ThemeDB.fallback_font, Vector2(-7, 6), "S" if kind == "shield" else ("»" if kind == "speed" else "M"), HORIZONTAL_ALIGNMENT_CENTER, 18.0, 17, Color("#fff4e7"))
		"enemy", "fire_enemy":
			var enemy_color := Color("#a5c63c") if kind == "enemy" else Color("#f85b28")
			draw_circle(Vector2.ZERO, size, enemy_color)
			draw_circle(Vector2(-6, -3), 3.0, Color.WHITE)
			draw_circle(Vector2(6, -3), 3.0, Color.WHITE)
			draw_circle(Vector2(-5, -3), 1.5, Color("#231e2a"))
			draw_circle(Vector2(7, -3), 1.5, Color("#231e2a"))
			draw_arc(Vector2(0, 3), 6.0, 0.1, PI - 0.1, 12, Color("#52232a"), 2.0)
		"lava":
			draw_rect(Rect2(Vector2(-size, -size), Vector2(size * 2, size * 2)), Color("#d82e20"))
			draw_line(Vector2(-size, -size), Vector2(size, -size), Color("#ffb637"), 8.0)
		"fire_hazard":
			draw_colored_polygon(PackedVector2Array([Vector2(-size,-size),Vector2(-size*0.72,-size*1.45),Vector2(-size*0.35,-size*0.9),Vector2(0,-size*1.7),Vector2(size*0.3,-size*0.85),Vector2(size*0.75,-size*1.35),Vector2(size,-size),Vector2(size,size*0.45),Vector2(-size,size*0.45)]), Color("#f04425"))
			draw_colored_polygon(PackedVector2Array([Vector2(-size*0.43,0),Vector2(-size*0.2,-size*0.75),Vector2(0,-size*0.4),Vector2(size*0.2,-size*0.85),Vector2(size*0.45,0),Vector2(size*0.35,size*0.35),Vector2(-size*0.35,size*0.35)]), Color("#ffd34e"))
		"rockfall_hazard":
			var rock := PackedVector2Array([Vector2(-size*0.85,-size*0.6),Vector2(-size*0.25,-size),Vector2(size*0.62,-size*0.82),Vector2(size,-size*0.15),Vector2(size*0.7,size*0.75),Vector2(-size*0.55,size),Vector2(-size,size*0.25)])
			draw_colored_polygon(rock, Color("#51434a"))
			draw_line(Vector2(-size*0.2,-size*0.55), Vector2(size*0.2,-size*0.05), Color("#ff8d38"), 2.5)
		"gate":
			draw_rect(Rect2(Vector2(-26, -70), Vector2(52, 80)), Color("#54434a"))
			draw_rect(Rect2(Vector2(-17, -57), Vector2(34, 67)), Color("#ff8a27"))
			draw_rect(Rect2(Vector2(-11, -50), Vector2(22, 57)), Color("#77f0e5"))
