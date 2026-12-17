extends AnimatableBody2D
class_name LavaMovingPlatform

@export var travel_distance: float = 62.0
@export var cycle_speed: float = 1.15
@export_enum("horizontal", "vertical", "diagonal") var movement_axis: String = "horizontal"
var origin: Vector2 = Vector2.ZERO
var phase_offset: float = 0.0

func _ready() -> void:
	origin = position

func _physics_process(_delta: float) -> void:
	var phase := Time.get_ticks_msec() / 1000.0 * cycle_speed + phase_offset
	match movement_axis:
		"vertical":
			position.y = origin.y + sin(phase) * travel_distance
		"diagonal":
			position.x = origin.x + sin(phase) * travel_distance
			position.y = origin.y + cos(phase) * travel_distance * 0.55
		_:
			position.x = origin.x + sin(phase) * travel_distance
