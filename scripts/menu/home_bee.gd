extends Node2D

const FLOWER_POSITIONS: Array[Vector2] = [
	Vector2(-32, -28), Vector2(16, -48), Vector2(62, -25)
]

@export var start_delay: float = 0.0

var rng := RandomNumberGenerator.new()
var delay_left: float = 0.0
var pause_left: float = 0.0
var flight_speed: float = 0.0
var target := Vector2.ZERO
var target_is_landing: bool = false
var moving: bool = false
var landed: bool = false
var facing: float = 1.0
var elapsed: float = 0.0

func _ready() -> void:
	rng.randomize()
	delay_left = start_delay
	visible = false
	var first_flower: Vector2 = FLOWER_POSITIONS[rng.randi_range(0, FLOWER_POSITIONS.size() - 1)]
	position = first_flower + Vector2(rng.randf_range(-15.0, 15.0), rng.randf_range(-12.0, 8.0))
	_choose_destination()

func _process(delta: float) -> void:
	if delay_left > 0.0:
		delay_left -= delta
		if delay_left > 0.0:
			return
		visible = true
	elapsed += delta
	if moving:
		var offset := target - position
		if offset.length() <= flight_speed * delta:
			position = target
			moving = false
			if target_is_landing:
				landed = true
				pause_left = rng.randf_range(1.0, 2.8)
			else:
				pause_left = rng.randf_range(0.25, 0.8)
		else:
			facing = 1.0 if offset.x >= 0.0 else -1.0
			position += offset.normalized() * flight_speed * delta
	elif pause_left > 0.0:
		pause_left -= delta
	else:
		landed = false
		_choose_destination()
	queue_redraw()

func _choose_destination() -> void:
	var flower: Vector2 = FLOWER_POSITIONS[rng.randi_range(0, FLOWER_POSITIONS.size() - 1)]
	target_is_landing = rng.randf() < 0.48
	if target_is_landing:
		target = flower + Vector2(rng.randf_range(-2.0, 2.0), rng.randf_range(-4.0, 1.0))
	else:
		target = flower + Vector2(rng.randf_range(-24.0, 24.0), rng.randf_range(-20.0, 18.0))
	flight_speed = rng.randf_range(22.0, 38.0)
	moving = true

func _draw() -> void:
	if not visible:
		return
	var bob := 0.0 if landed else sin(elapsed * 9.0) * 1.2
	var wing_flap := sin(elapsed * 34.0) * 0.35
	draw_set_transform(Vector2(-1.2, -2.0 + bob), -wing_flap, Vector2(1.25, 0.55))
	draw_circle(Vector2.ZERO, 2.5, Color(0.88, 0.96, 1.0, 0.78))
	draw_set_transform(Vector2(1.4, -2.1 + bob), wing_flap, Vector2(1.25, 0.55))
	draw_circle(Vector2.ZERO, 2.3, Color(0.84, 0.94, 1.0, 0.72))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing * 1.35, 0.78))
	draw_circle(Vector2.ZERO, 3.2, Color("#f6bd36"))
	draw_line(Vector2(-1.2, -2.5), Vector2(-1.2, 2.5), Color("#332426"), 1.6, true)
	draw_line(Vector2(1.1, -2.4), Vector2(1.1, 2.4), Color("#332426"), 1.4, true)
	draw_circle(Vector2(4.0, 0.0), 1.6, Color("#30252b"))
	draw_circle(Vector2(4.5, -0.5), 0.45, Color.WHITE)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
