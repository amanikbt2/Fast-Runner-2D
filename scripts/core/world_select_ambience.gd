extends Control

const DESIGN_SIZE := Vector2(1280.0, 720.0)
const WORLD_MARKERS := [
	Vector2(148, 395), Vector2(475, 396), Vector2(744, 393),
	Vector2(1008, 385), Vector2(1197, 378)
]
const PATH_STONES := [
	Vector2(236, 449), Vector2(364, 468), Vector2(476, 453), Vector2(558, 464),
	Vector2(644, 447), Vector2(736, 464), Vector2(820, 448), Vector2(911, 463),
	Vector2(1006, 443), Vector2(1093, 458), Vector2(1192, 435)
]

var elapsed := 0.0
var ember_seeds: Array[Vector4] = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	for index in range(22):
		var x := 96.0 + fposmod(float(index) * 59.0, 190.0)
		var y := 190.0 + fposmod(float(index) * 47.0, 205.0)
		ember_seeds.append(Vector4(x, y, 14.0 + float(index % 5) * 8.0, float(index) * 0.73))

func _process(delta: float) -> void:
	elapsed += delta
	queue_redraw()

func _draw() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var screen_scale := Vector2(size.x / DESIGN_SIZE.x, size.y / DESIGN_SIZE.y)
	var unit_scale := minf(screen_scale.x, screen_scale.y)
	_draw_volcano(screen_scale, unit_scale)
	_draw_birds(screen_scale, unit_scale)
	_draw_jungle_trees(screen_scale, unit_scale)
	_draw_water_glints(screen_scale, unit_scale)
	_draw_path_shimmer(screen_scale, unit_scale)
	_draw_world_markers(screen_scale, unit_scale)

func _draw_volcano(screen_scale: Vector2, unit_scale: float) -> void:
	var pulse := 0.5 + 0.5 * sin(elapsed * 2.8)
	var crater := Vector2(157.0, 183.0) * screen_scale
	draw_circle(crater, (36.0 + pulse * 7.0) * unit_scale, Color(1.0, 0.35, 0.08, 0.10 + pulse * 0.07))
	draw_circle(crater, (20.0 + pulse * 3.5) * unit_scale, Color(1.0, 0.72, 0.14, 0.13 + pulse * 0.11))
	for index in range(10):
		var progress := fposmod(elapsed * 0.21 + float(index) / 10.0, 1.0)
		var sway := sin(elapsed * 0.8 + float(index) * 1.2) * (5.0 + progress * 16.0)
		var center := Vector2(157.0 + sway, 172.0 - progress * 88.0) * screen_scale
		var radius := (7.0 + progress * 11.0) * unit_scale
		var alpha := 0.28 * (1.0 - progress)
		draw_circle(center, radius, Color(0.29, 0.20, 0.28, alpha))
		draw_circle(center + Vector2(-radius * 0.35, -radius * 0.18), radius * 0.62, Color(0.48, 0.31, 0.31, alpha * 0.55))
	for index in range(ember_seeds.size()):
		var seed := ember_seeds[index]
		var drift := sin(elapsed * 0.9 + seed.w) * 10.0
		var rise := fposmod(elapsed * seed.z + seed.w * 13.0, 120.0)
		var ember := Vector2(seed.x + drift, seed.y - rise) * screen_scale
		var flicker := 0.45 + 0.55 * sin(elapsed * 5.0 + seed.w)
		draw_circle(ember, (1.5 + flicker) * unit_scale, Color(1.0, 0.75, 0.28, 0.45 + flicker * 0.35))
		draw_circle(ember, (4.0 + flicker * 2.0) * unit_scale, Color(1.0, 0.35, 0.08, 0.09 + flicker * 0.05))

func _draw_birds(screen_scale: Vector2, unit_scale: float) -> void:
	var sky_paths := [
		Vector4(360.0, 218.0, 17.0, 0.2), Vector4(416.0, 244.0, 12.0, 1.4),
		Vector4(790.0, 211.0, 14.0, 2.7), Vector4(1090.0, 210.0, 18.0, 0.9),
		Vector4(1150.0, 245.0, 11.0, 3.5)
	]
	for index in range(sky_paths.size()):
		var bird: Vector4 = sky_paths[index]
		var x := fposmod(bird.x + elapsed * bird.z, DESIGN_SIZE.x + 36.0) - 18.0
		var y := bird.y + sin(elapsed * 1.1 + bird.w) * 7.0
		var flap := sin(elapsed * 5.3 + bird.w) * 4.2
		var center := Vector2(x, y) * screen_scale
		var wing := (6.5 + float(index % 2) * 2.0) * unit_scale
		var color := Color(0.12, 0.22, 0.31, 0.72)
		draw_line(center + Vector2(-wing, 2.0 * unit_scale), center + Vector2(0, flap * unit_scale), color, 1.8 * unit_scale, true)
		draw_line(center + Vector2(0, flap * unit_scale), center + Vector2(wing, 2.0 * unit_scale), color, 1.8 * unit_scale, true)

func _draw_jungle_trees(screen_scale: Vector2, unit_scale: float) -> void:
	var canopy_centers := [Vector2(896, 245), Vector2(968, 222), Vector2(1045, 256)]
	for tree_index in range(canopy_centers.size()):
		var origin: Vector2 = canopy_centers[tree_index] * screen_scale
		var sway := sin(elapsed * 1.4 + float(tree_index) * 1.8) * 3.0 * unit_scale
		var leaf_color: Color = [Color("#43a83e", 0.30), Color("#59b840", 0.32), Color("#318d3d", 0.34)][tree_index]
		for leaf_index in range(5):
			var angle := TAU * float(leaf_index) / 5.0 + elapsed * 0.18 + float(tree_index) * 0.7
			var offset := Vector2(cos(angle) * 14.0 * unit_scale + sway, sin(angle) * 7.0 * unit_scale)
			var leaf_center := origin + offset
			draw_set_transform(leaf_center, angle * 0.45, Vector2(1.0, 0.72) * unit_scale)
			draw_circle(Vector2.ZERO, 8.0, leaf_color)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_water_glints(screen_scale: Vector2, unit_scale: float) -> void:
	var waterfalls := [Vector2(220, 392), Vector2(726, 412), Vector2(1090, 411)]
	for fall_index in range(waterfalls.size()):
		var origin: Vector2 = waterfalls[fall_index] * screen_scale
		for streak_index in range(4):
			var y := fposmod(elapsed * (34.0 + float(streak_index) * 8.0) + float(streak_index) * 26.0 + float(fall_index) * 37.0, 75.0)
			var x := sin(elapsed * 1.7 + float(streak_index)) * 5.0 * unit_scale
			var start := origin + Vector2(x, y * screen_scale.y)
			draw_line(start, start + Vector2(0.0, 9.0 * unit_scale), Color(0.75, 0.96, 1.0, 0.46), 1.5 * unit_scale, true)

func _draw_path_shimmer(screen_scale: Vector2, unit_scale: float) -> void:
	var sweep := fposmod(elapsed * 0.13, 1.0)
	var shimmer_index := int(sweep * float(PATH_STONES.size() - 1))
	var local_sweep := fposmod(sweep * float(PATH_STONES.size() - 1), 1.0)
	var start: Vector2 = PATH_STONES[shimmer_index] * screen_scale
	var end: Vector2 = PATH_STONES[mini(shimmer_index + 1, PATH_STONES.size() - 1)] * screen_scale
	var glint := start.lerp(end, local_sweep)
	draw_line(glint + Vector2(-8.0, -3.0) * unit_scale, glint + Vector2(7.0, 3.0) * unit_scale, Color(1.0, 0.96, 0.81, 0.85), 2.0 * unit_scale, true)
	draw_circle(glint, 3.2 * unit_scale, Color(1.0, 0.9, 0.6, 0.7))

func _draw_world_markers(screen_scale: Vector2, unit_scale: float) -> void:
	for index in range(WORLD_MARKERS.size()):
		var center: Vector2 = WORLD_MARKERS[index] * screen_scale
		var active := index == 0
		var cycle := 0.5 + 0.5 * sin(elapsed * (2.5 if active else 1.25) + float(index) * 0.9)
		var radius := (40.0 if active else 34.0) * (1.0 + cycle * (0.075 if active else 0.025)) * unit_scale
		var glow := Color(1.0, 0.63, 0.12, 0.08 + cycle * 0.08) if active else Color(0.75, 0.9, 1.0, 0.035 + cycle * 0.035)
		draw_circle(center, radius * 1.12, glow)
		draw_arc(center, radius, 0.0, TAU, 64, Color(1.0, 0.9, 0.52, 0.52) if active else Color(0.85, 0.95, 1.0, 0.28), 2.2 * unit_scale, true)
		var shine := fposmod(elapsed * 0.34 + float(index) * 0.21, 1.0)
		var shine_x := (shine - 0.5) * radius * 1.35
		var shine_y := -sqrt(maxf(0.0, radius * radius - shine_x * shine_x)) * 0.55
		var shine_center := center + Vector2(shine_x, shine_y)
		draw_line(shine_center + Vector2(-5, 3) * unit_scale, shine_center + Vector2(5, -3) * unit_scale, Color(1.0, 1.0, 0.92, 0.5 + cycle * 0.4), 2.2 * unit_scale, true)
