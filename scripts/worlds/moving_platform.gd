extends AnimatableBody2D
class_name LavaMovingPlatform

@export var travel_distance: float = 62.0
@export var cycle_speed: float = 1.15
var origin_x: float = 0.0
var phase_offset: float = 0.0

func _ready() -> void:
	origin_x = position.x

func _physics_process(_delta: float) -> void:
	position.x = origin_x + sin(Time.get_ticks_msec() / 1000.0 * cycle_speed + phase_offset) * travel_distance
