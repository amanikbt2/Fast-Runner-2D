extends Control

const DESIGN_SIZE := Vector2(1280.0, 720.0)
var embers: Array[Vector3] = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for index in range(34):
		var x := fposmod(73.0 + float(index) * 193.0, DESIGN_SIZE.x)
		var y := fposmod(91.0 + float(index) * 127.0, DESIGN_SIZE.y)
		var speed := 18.0 + float(index % 5) * 7.0
		embers.append(Vector3(x, y, speed))

func _process(delta: float) -> void:
	for index in range(embers.size()):
		var ember := embers[index]
		var drift := sin(Time.get_ticks_msec() * 0.0014 + float(index)) * 10.0
		ember.x = fposmod(ember.x + drift * delta, DESIGN_SIZE.x)
		ember.y -= ember.z * delta
		if ember.y < -12.0:
			ember.y = DESIGN_SIZE.y + 8.0
		embers[index] = ember
	queue_redraw()

func _draw() -> void:
	var viewport_size := size
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return
	var sx := viewport_size.x / DESIGN_SIZE.x
	var sy := viewport_size.y / DESIGN_SIZE.y
	var scale := Vector2(sx, sy)
	var sky_top := Color("#ffb04b")
	var sky_bottom := Color("#651d28")
	for stripe in range(48):
		var amount := float(stripe) / 47.0
		var y := float(stripe) * DESIGN_SIZE.y / 48.0
		draw_rect(Rect2(Vector2(0.0, y) * scale, Vector2(DESIGN_SIZE.x * sx, DESIGN_SIZE.y / 48.0 * sy + 1.0)), sky_top.lerp(sky_bottom, amount), true)

	# Atmospheric mountain layers, fading from warm distant peaks to dark foreground.
	_draw_polygon([Vector2(0, 445), Vector2(130, 318), Vector2(255, 412), Vector2(390, 280), Vector2(535, 424), Vector2(690, 300), Vector2(850, 420), Vector2(1010, 288), Vector2(1160, 408), Vector2(1280, 330), Vector2(1280, 720), Vector2(0, 720)], Color("#a44338"), scale)
	_draw_polygon([Vector2(0, 500), Vector2(160, 375), Vector2(310, 474), Vector2(500, 343), Vector2(655, 486), Vector2(835, 355), Vector2(1010, 472), Vector2(1165, 350), Vector2(1280, 420), Vector2(1280, 720), Vector2(0, 720)], Color("#71313a"), scale)
	_draw_polygon([Vector2(0, 565), Vector2(170, 445), Vector2(330, 535), Vector2(500, 408), Vector2(690, 560), Vector2(865, 435), Vector2(1040, 555), Vector2(1190, 425), Vector2(1280, 480), Vector2(1280, 720), Vector2(0, 720)], Color("#39232f"), scale)

	# Central volcano and its hot crater.
	_draw_polygon([Vector2(425, 546), Vector2(506, 436), Vector2(566, 358), Vector2(610, 275), Vector2(640, 236), Vector2(674, 292), Vector2(720, 388), Vector2(790, 470), Vector2(858, 548)], Color("#442532"), scale)
	_draw_polygon([Vector2(565, 365), Vector2(610, 275), Vector2(640, 236), Vector2(674, 292), Vector2(718, 390), Vector2(681, 360), Vector2(648, 335), Vector2(621, 365)], Color("#ff672b"), scale)
	_draw_polygon([Vector2(616, 303), Vector2(640, 236), Vector2(660, 291), Vector2(646, 279), Vector2(632, 300)], Color("#ffe17a"), scale)
	draw_circle(Vector2(640.0 * sx, 311.0 * sy), 116.0 * minf(sx, sy), Color("#ff812c", 0.09))
	draw_circle(Vector2(640.0 * sx, 311.0 * sy), 78.0 * minf(sx, sy), Color("#ffb13d", 0.07))

	# Glowing lava river and foreground banks.
	draw_rect(Rect2(Vector2(0.0, 631.0) * scale, Vector2(DESIGN_SIZE.x * sx, 89.0 * sy)), Color("#a72e24"), true)
	_draw_polygon([Vector2(0, 622), Vector2(130, 601), Vector2(285, 627), Vector2(425, 595), Vector2(560, 622), Vector2(735, 593), Vector2(890, 624), Vector2(1040, 596), Vector2(1188, 623), Vector2(1280, 600), Vector2(1280, 720), Vector2(0, 720)], Color("#30212a"), scale)
	_draw_polygon([Vector2(0, 635), Vector2(140, 618), Vector2(285, 639), Vector2(420, 613), Vector2(560, 636), Vector2(735, 610), Vector2(890, 640), Vector2(1040, 615), Vector2(1188, 638), Vector2(1280, 618), Vector2(1280, 636), Vector2(1188, 656), Vector2(1040, 633), Vector2(890, 658), Vector2(735, 628), Vector2(560, 654), Vector2(420, 631), Vector2(285, 657), Vector2(140, 636), Vector2(0, 653)], Color("#ff9c35"), scale)
	draw_line(Vector2(0.0, 648.0) * scale, Vector2(1280.0 * sx, 648.0 * sy), Color("#ffcf62", 0.8), maxf(2.0, 3.0 * minf(sx, sy)))

	for index in range(embers.size()):
		var ember := embers[index]
		var center := Vector2(ember.x * sx, ember.y * sy)
		var radius := (2.0 + float(index % 3)) * minf(sx, sy)
		draw_circle(center, radius * 2.8, Color("#ff792e", 0.16))
		draw_circle(center, radius, Color("#ffd06a", 0.88))

func _draw_polygon(points: Array[Vector2], color: Color, scale: Vector2) -> void:
	var scaled_points := PackedVector2Array()
	for point in points:
		scaled_points.append(point * scale)
	draw_colored_polygon(scaled_points, color)
