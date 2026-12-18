extends Node2D

const SCREEN_WIDTH := 1280.0
const FLIGHT_WIDTH := 1720.0
const BIRD_COLOR := Color(0.09, 0.19, 0.29, 0.78)
const BIRD_HIGHLIGHT := Color(0.72, 0.86, 0.93, 0.52)

var elapsed := 0.0
var flocks: Array[Dictionary] = [
	{"start": -80.0, "speed": 34.0, "height": 116.0, "phase": 0.1, "size": 1.0, "count": 4},
	{"start": 510.0, "speed": 25.0, "height": 232.0, "phase": 2.4, "size": 0.72, "count": 3},
	{"start": 1110.0, "speed": 43.0, "height": 174.0, "phase": 4.2, "size": 0.84, "count": 3}
]

func _process(delta: float) -> void:
	elapsed += delta
	queue_redraw()

func _draw() -> void:
	for flock_index in range(flocks.size()):
		var flock: Dictionary = flocks[flock_index]
		var leader_x := fposmod(float(flock.start) + elapsed * float(flock.speed) + 200.0, FLIGHT_WIDTH) - 200.0
		var flock_phase := elapsed * 0.7 + float(flock.phase)
		var base_y := float(flock.height) + sin(flock_phase) * 12.0
		for bird_index in range(int(flock.count)):
			var spacing := float(bird_index) * 23.0
			var stagger := sin(flock_phase + float(bird_index) * 1.8) * 9.0
			var bird_x := leader_x - spacing
			var bird_y := base_y + stagger + float(bird_index % 2) * 8.0
			if bird_x < -40.0 or bird_x > SCREEN_WIDTH + 40.0:
				continue
			var wing_phase := elapsed * (7.0 + float(flock_index)) + float(bird_index) * 1.45
			_draw_bird(Vector2(bird_x, bird_y), float(flock.size) * (1.0 - float(bird_index) * 0.055), wing_phase)

func _draw_bird(at: Vector2, bird_scale: float, wing_phase: float) -> void:
	var flap := sin(wing_phase) * 6.0
	var span := 11.0 * bird_scale
	var stroke := 2.5 * bird_scale
	var left_tip := at + Vector2(-span, -flap - 1.0 * bird_scale)
	var right_tip := at + Vector2(span, -flap - 1.0 * bird_scale)
	var left_elbow := at + Vector2(-span * 0.42, 2.0 * bird_scale + flap * 0.25)
	var right_elbow := at + Vector2(span * 0.42, 2.0 * bird_scale + flap * 0.25)
	draw_line(left_tip, left_elbow, BIRD_COLOR, stroke, true)
	draw_line(left_elbow, at, BIRD_COLOR, stroke, true)
	draw_line(at, right_elbow, BIRD_COLOR, stroke, true)
	draw_line(right_elbow, right_tip, BIRD_COLOR, stroke, true)
	draw_line(left_tip + Vector2(0.0, 1.3), left_elbow + Vector2(0.0, 1.3), BIRD_HIGHLIGHT, 0.8 * bird_scale, true)
	draw_line(right_elbow + Vector2(0.0, 1.3), right_tip + Vector2(0.0, 1.3), BIRD_HIGHLIGHT, 0.8 * bird_scale, true)
