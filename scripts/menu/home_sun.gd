extends Node2D

const RAY_COUNT := 14

var elapsed := 0.0

func _process(delta: float) -> void:
	elapsed += delta
	queue_redraw()

func _draw() -> void:
	var pulse := 1.0 + sin(elapsed * 1.15) * 0.035
	var ray_rotation := elapsed * 0.045

	# Soft concentric color layers give the sun a warm halo without a hard edge.
	draw_circle(Vector2.ZERO, 91.0 * pulse, Color(1.0, 0.68, 0.18, 0.035))
	draw_circle(Vector2.ZERO, 75.0 * pulse, Color(1.0, 0.73, 0.24, 0.055))
	draw_circle(Vector2.ZERO, 60.0 * pulse, Color(1.0, 0.80, 0.34, 0.085))

	for ray_index in range(RAY_COUNT):
		var angle := ray_rotation + TAU * float(ray_index) / float(RAY_COUNT)
		var direction := Vector2(cos(angle), sin(angle))
		var inner_radius := 45.0 * pulse
		var outer_radius := (61.0 if ray_index % 2 == 0 else 56.0) * pulse
		var alpha := 0.34 if ray_index % 2 == 0 else 0.22
		draw_line(direction * inner_radius, direction * outer_radius, Color(1.0, 0.86, 0.48, alpha), 2.0, true)

	draw_circle(Vector2.ZERO, 38.0 * pulse, Color(1.0, 0.60, 0.12, 0.48))
	draw_circle(Vector2.ZERO, 33.0 * pulse, Color(1.0, 0.84, 0.35, 0.96))
	draw_circle(Vector2(-7.0, -8.0), 20.0 * pulse, Color(1.0, 0.94, 0.63, 0.36))
	draw_arc(Vector2.ZERO, 34.0 * pulse, deg_to_rad(205.0), deg_to_rad(332.0), 48, Color(1.0, 0.98, 0.73, 0.62), 1.5, true)
