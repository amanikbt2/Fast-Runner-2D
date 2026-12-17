extends Area2D
class_name WorldObject

const KENNEY_CANDY_TEXTURE := preload("res://assets/kenney/kenney_pixel-platformer-food-expansion/Tiles/tile_0041.png")

signal touched(object: WorldObject, actor: Node2D)
var kind: String = "coin"
var world_theme: String = "volcano"
var size: float = 16.0
var tint: Color = Color("#ffd34e")
var phase: float = 0.0
var active: bool = true
var patrol_left: float = 0.0
var patrol_right: float = 0.0
var patrol_speed: float = 80.0
var direction: float = -1.0
var base_y: float = 0.0
var contact_dot := Vector2.ZERO
var show_contact_dot := false
var show_collision_debug := false
var boss_hit_points: int = 3

func configure(object_kind: String, radius: float = 15.0) -> void:
	kind = object_kind
	size = radius
	monitoring = true
	var collision := CollisionShape2D.new()
	if kind == "fire_hazard":
		# Keep the damage area inside the drawn block so a visible overlap is needed.
		var fire_box := RectangleShape2D.new()
		fire_box.size = Vector2(size * 2.0 - 12.0, size * 1.8 - 8.0)
		collision.shape = fire_box
		collision.position.y = -size * 0.5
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
		position.y = base_y
	elif kind == "volcano_boss":
		position.y = base_y + sin(phase * 1.7) * 4.0
	else:
		position.y = base_y + sin(phase * 2.5) * 4.0
	queue_redraw()

func _on_body_entered(body: Node2D) -> void:
	if active and body is RunnerPlayer:
		if kind == "fire_hazard":
			var hurtbox := _fire_hurtbox()
			var local_position := to_local(body.global_position)
			contact_dot = Vector2(
				clampf(local_position.x, hurtbox.position.x, hurtbox.end.x),
				clampf(local_position.y, hurtbox.position.y, hurtbox.end.y)
			)
			show_contact_dot = true
		queue_redraw()
		touched.emit(self, body)

func set_collision_debug(enabled: bool) -> void:
	show_collision_debug = enabled
	queue_redraw()

func consume() -> void:
	active = false
	set_deferred("monitoring", false)
	visible = false
	queue_free()

func _draw() -> void:
	match kind:
		"coin":
			draw_circle(Vector2(1.0, 2.0), size, Color("#713418"))
			draw_circle(Vector2.ZERO, size, Color("#f7781c"))
			draw_circle(Vector2.ZERO, size * 0.77, Color("#ffc52e"))
			var star := PackedVector2Array()
			for point_index in range(10):
				var angle := -PI * 0.5 + float(point_index) * PI / 5.0
				var radius := size * (0.56 if point_index % 2 == 0 else 0.25)
				star.append(Vector2(cos(angle), sin(angle)) * radius)
			draw_colored_polygon(star, Color("#ffef75"))
			draw_arc(Vector2.ZERO, size * 0.86, -2.5, -1.0, 12, Color("#fff6b0"), 2.0)
		"candy":
			draw_texture_rect(KENNEY_CANDY_TEXTURE, Rect2(Vector2(-size, -size), Vector2(size * 2.0, size * 2.0)), false)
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
			var enemy_colors := {
				"volcano": [Color("#a5c63c"), Color("#f85b28")],
				"desert": [Color("#d4ae56"), Color("#d65b35")],
				"ice": [Color("#78d9ed"), Color("#f1fbff")],
				"jungle": [Color("#70b84b"), Color("#d45c43")],
				"space": [Color("#9670e8"), Color("#e252a8")]
			}
			var enemy_palette: Array = enemy_colors.get(world_theme, enemy_colors.volcano)
			var enemy_color: Color = enemy_palette[0] if kind == "enemy" else enemy_palette[1]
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
			var fire_box := Rect2(Vector2(-size, -size * 1.4), Vector2(size * 2.0, size * 1.8))
			draw_rect(fire_box, Color("#c92f32"), true)
			draw_rect(fire_box, Color("#ffb34a"), false, 3.0)
			draw_string(ThemeDB.fallback_font, Vector2(-size, size * 0.05), "FIRE", HORIZONTAL_ALIGNMENT_CENTER, size * 2.0, 12, Color.WHITE)
			var hurtbox := _fire_hurtbox()
			if show_collision_debug:
				draw_rect(hurtbox, Color(1.0, 0.0, 0.0, 0.16), true)
				draw_rect(hurtbox, Color("#ff1717"), false, 2.0)
				if show_contact_dot:
					draw_circle(contact_dot, 5.0, Color("#ff1717"))
					draw_circle(contact_dot, 2.0, Color.WHITE)
		"volcano_boss":
			var spike_points := PackedVector2Array([
				Vector2(-size * 0.8, -size * 0.4), Vector2(-size * 0.62, -size * 1.08), Vector2(-size * 0.2, -size * 0.72),
				Vector2(size * 0.15, -size * 1.12), Vector2(size * 0.38, -size * 0.68), Vector2(size * 0.82, -size * 0.9),
				Vector2(size * 0.72, -size * 0.35), Vector2(size, size * 0.15), Vector2(size * 0.58, size * 0.78),
				Vector2(-size * 0.6, size * 0.78), Vector2(-size, size * 0.12)
			])
			draw_colored_polygon(spike_points, Color("#482335"))
			draw_circle(Vector2.ZERO, size * 0.72, Color("#9f352d"))
			draw_circle(Vector2(size * 0.28, -size * 0.14), 5.0, Color("#fff1b0"))
			draw_circle(Vector2(size * 0.3, -size * 0.14), 2.0, Color("#251a28"))
			draw_line(Vector2(size * 0.15, size * 0.2), Vector2(size * 0.55, size * 0.2), Color("#ffb34a"), 3.0)
			for pip in range(3):
				draw_circle(Vector2(-8.0 + pip * 8.0, -size * 1.18), 2.5, Color("#ff6b43") if pip < boss_hit_points else Color("#4d3a43"))
		"rockfall_hazard":
			var rock := PackedVector2Array([Vector2(-size*0.85,-size*0.6),Vector2(-size*0.25,-size),Vector2(size*0.62,-size*0.82),Vector2(size,-size*0.15),Vector2(size*0.7,size*0.75),Vector2(-size*0.55,size),Vector2(-size,size*0.25)])
			var hazard_colors := {
				"volcano": [Color("#51434a"), Color("#ff8d38")],
				"desert": [Color("#896344"), Color("#e7bb67")],
				"ice": [Color("#71a8c8"), Color("#e5fbff")],
				"jungle": [Color("#64543d"), Color("#a9db65")],
				"space": [Color("#504779"), Color("#c195ff")]
			}
			var hazard_palette: Array = hazard_colors.get(world_theme, hazard_colors.volcano)
			draw_colored_polygon(rock, hazard_palette[0])
			draw_line(Vector2(-size*0.2,-size*0.55), Vector2(size*0.2,-size*0.05), hazard_palette[1], 2.5)
		"gate":
			draw_rect(Rect2(Vector2(-26, -70), Vector2(52, 80)), Color("#54434a"))
			draw_rect(Rect2(Vector2(-17, -57), Vector2(34, 67)), Color("#ff8a27"))
			draw_rect(Rect2(Vector2(-11, -50), Vector2(22, 57)), Color("#77f0e5"))
	if show_collision_debug and kind != "fire_hazard":
		draw_arc(Vector2.ZERO, size, 0.0, TAU, 32, Color("#ff1717"), 2.0)

func _fire_hurtbox() -> Rect2:
	var hurtbox_size := Vector2(size * 2.0 - 12.0, size * 1.8 - 8.0)
	return Rect2(Vector2(-hurtbox_size.x * 0.5, -size * 0.5 - hurtbox_size.y * 0.5), hurtbox_size)
