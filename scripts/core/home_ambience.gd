extends Control

const DESIGN_SIZE := Vector2(1280.0, 720.0)

var elapsed := 0.0
var specks: Array[Vector4] = []
var birds: Array[Vector4] = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	for index in range(28):
		var x := fposmod(47.0 + float(index) * 173.0, DESIGN_SIZE.x)
		var y := 105.0 + fposmod(float(index) * 113.0, 420.0)
		var drift := 4.0 + float(index % 5) * 2.0
		var radius := 0.8 + float(index % 3) * 0.35
		specks.append(Vector4(x, y, drift, radius))
	var bird_x_positions := [260.0, 1070.0, 1160.0, 350.0]
	var bird_y_positions := [330.0, 310.0, 165.0, 390.0]
	var bird_speeds := [12.0, 9.0, 7.0, 10.0]
	for index in range(4):
		var x := float(bird_x_positions[index])
		var y := float(bird_y_positions[index])
		var speed := float(bird_speeds[index])
		birds.append(Vector4(x, y, speed, float(index) * 1.7))

func _process(delta: float) -> void:
	elapsed += delta
	queue_redraw()

func _draw() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var scale := Vector2(size.x / DESIGN_SIZE.x, size.y / DESIGN_SIZE.y)
	for index in range(specks.size()):
		var speck := specks[index]
		var x := fposmod(speck.x + elapsed * speck.z, DESIGN_SIZE.x)
		var y := speck.y + sin(elapsed * 1.3 + float(index)) * 2.0
		var center := Vector2(x, y) * scale
		var radius := speck.w * minf(scale.x, scale.y)
		var color := Color("#fff2c4", 0.38)
		var halo_color := color
		halo_color.a = 0.12
		draw_circle(center, radius * 2.8, halo_color)
		draw_circle(center, radius, color)

	for bird in birds:
		var x := fposmod(bird.x + elapsed * bird.z, DESIGN_SIZE.x + 24.0) - 12.0
		var y := bird.y + sin(elapsed * 1.1 + bird.w) * 5.0
		var flap := sin(elapsed * 5.5 + bird.w) * 3.0
		var center := Vector2(x, y) * scale
		var wing_width := 8.0 * scale.x
		var wing_lift := flap * scale.y
		var bird_color := Color("#273f56", 0.58)
		draw_line(center + Vector2(-wing_width, 2.0 * scale.y), center + Vector2(0.0, wing_lift), bird_color, 2.0 * minf(scale.x, scale.y), true)
		draw_line(center + Vector2(0.0, wing_lift), center + Vector2(wing_width, 2.0 * scale.y), bird_color, 2.0 * minf(scale.x, scale.y), true)

	_draw_volcano_smoke(scale)

func _draw_volcano_smoke(screen_scale: Vector2) -> void:
	var uniform_scale := minf(screen_scale.x, screen_scale.y)
	for index in range(12):
		var progress := fposmod(elapsed * 0.19 + float(index) / 12.0, 1.0)
		var drift := sin(elapsed * 0.75 + float(index) * 1.35) * (7.0 + progress * 17.0)
		var center := Vector2(1000.0 + drift, 172.0 - progress * 158.0) * screen_scale
		var puff_size := (9.0 + progress * 18.0) * uniform_scale
		var opacity := (0.22 * (1.0 - progress)) * (0.78 + 0.22 * sin(elapsed * 1.7 + float(index)))
		draw_set_transform(center, sin(elapsed * 0.45 + float(index)) * 0.06, Vector2(puff_size * 1.45, puff_size))
		draw_circle(Vector2.ZERO, 1.0, Color(0.28, 0.22, 0.31, opacity))
		draw_circle(Vector2(-0.24, -0.12), 0.62, Color(0.43, 0.32, 0.36, opacity * 0.48))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
