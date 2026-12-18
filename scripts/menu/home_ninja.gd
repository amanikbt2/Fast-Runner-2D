extends Node2D

var idle_time: float = 0.0
var base_y: float = 0.0
var rng := RandomNumberGenerator.new()
var blink_cooldown: float = 0.0
var blink_time_left: float = 0.0
var look_cooldown: float = 0.0
var look_direction: float = 0.0

func _ready() -> void:
	base_y = position.y
	rng.randomize()
	blink_cooldown = rng.randf_range(1.8, 4.2)
	look_cooldown = rng.randf_range(1.5, 3.5)
	set_process(true)

func _process(delta: float) -> void:
	idle_time += delta
	if blink_time_left > 0.0:
		blink_time_left = maxf(0.0, blink_time_left - delta)
	else:
		blink_cooldown -= delta
		if blink_cooldown <= 0.0:
			blink_time_left = 0.13
			blink_cooldown = rng.randf_range(2.0, 5.0)
	look_cooldown -= delta
	if look_cooldown <= 0.0:
		look_direction = float(rng.randi_range(-1, 1))
		look_cooldown = rng.randf_range(2.2, 4.8)
	position.y = base_y + sin(idle_time * 2.1) * 2.5
	rotation = sin(idle_time * 1.4) * 0.012 + look_direction * 0.018
	queue_redraw()

func _draw() -> void:
	var sway := sin(idle_time * 2.4)
	var arm_bob := sin(idle_time * 2.1) * 1.5
	# Ground shadow and a red scarf that sways behind the idle runner.
	_draw_shape([
		Vector2(-27, 2), Vector2(-17, -4), Vector2(19, -4), Vector2(29, 2),
		Vector2(18, 6), Vector2(-17, 6)
	], Color(0.09, 0.045, 0.07, 0.62), Color.TRANSPARENT)
	_draw_shape([
		Vector2(-12, -85), Vector2(-32, -91), Vector2(-62, -83 + sway * 5),
		Vector2(-45, -77 + sway * 4), Vector2(-69, -69 + sway * 7),
		Vector2(-35, -68 + sway * 4), Vector2(-10, -73)
	], Color("#d92e43"), Color("#762338"))
	draw_polyline(PackedVector2Array([
		Vector2(-27, -84), Vector2(-50, -81 + sway * 4), Vector2(-36, -79 + sway * 4)
	]), Color("#ff7580"), 2.2, true)

	# Planted boots and bent legs make this an idle pose rather than a running cycle.
	_draw_shape([
		Vector2(-17, -43), Vector2(0, -40), Vector2(-5, -20), Vector2(-19, -10),
		Vector2(-28, -13), Vector2(-24, -25)
	], Color("#182331"), Color("#0b111b"))
	_draw_shape([
		Vector2(2, -42), Vector2(20, -43), Vector2(24, -22), Vector2(17, -10),
		Vector2(4, -11), Vector2(-2, -23)
	], Color("#202d3b"), Color("#0b111b"))
	_draw_shape([
		Vector2(-25, -15), Vector2(-12, -18), Vector2(-7, -9), Vector2(-11, -2),
		Vector2(-34, -2), Vector2(-37, -6)
	], Color("#a8322d"), Color("#391f2a"))
	_draw_shape([
		Vector2(8, -15), Vector2(23, -17), Vector2(31, -8), Vector2(28, -2),
		Vector2(5, -2), Vector2(2, -7)
	], Color("#a8322d"), Color("#391f2a"))
	draw_line(Vector2(-34, -5), Vector2(-12, -5), Color("#f4a04a"), 2.0)
	draw_line(Vector2(7, -5), Vector2(28, -5), Color("#f4a04a"), 2.0)

	# Compact red-and-charcoal tunic, belt, and ready stance arms.
	_draw_shape([
		Vector2(-17, -83), Vector2(-7, -91), Vector2(11, -89), Vector2(21, -79),
		Vector2(17, -48), Vector2(9, -39), Vector2(-13, -40), Vector2(-21, -51)
	], Color("#b6382d"), Color("#421e2b"))
	_draw_shape([
		Vector2(-7, -82), Vector2(2, -84), Vector2(12, -77), Vector2(7, -57),
		Vector2(-3, -55), Vector2(-12, -66)
	], Color("#e45437"), Color("#8e2a2d"))
	_draw_shape([
		Vector2(-20, -55), Vector2(18, -56), Vector2(19, -48), Vector2(-18, -47)
	], Color("#202b39"), Color("#101722"))
	draw_rect(Rect2(Vector2(-3, -56), Vector2(7, 9)), Color("#e7b55d"))
	_draw_shape([
		Vector2(-14, -79), Vector2(-23, -73), Vector2(-30, -58),
		Vector2(-24, -53), Vector2(-17, -62), Vector2(-8, -69)
	], Color("#243446"), Color("#101722"))
	_draw_shape([
		Vector2(13, -79), Vector2(22, -73), Vector2(29, -61),
		Vector2(25, -53), Vector2(17, -58), Vector2(8, -67 + arm_bob)
	], Color("#243446"), Color("#101722"))
	draw_circle(Vector2(-25, -54), 6.0, Color("#d49a7c"))
	draw_circle(Vector2(24, -54 + arm_bob), 6.0, Color("#d49a7c"))

	# Hood, spiky hair, red headband, focused eyes, and a dark face wrap.
	draw_circle(Vector2(0, -105), 25.0, Color("#172230"))
	_draw_shape([
		Vector2(-22, -116), Vector2(-28, -127), Vector2(-17, -123),
		Vector2(-12, -140), Vector2(-3, -127), Vector2(5, -143),
		Vector2(10, -128), Vector2(23, -136), Vector2(20, -119),
		Vector2(27, -112), Vector2(16, -109), Vector2(-14, -109)
	], Color("#292333"), Color("#111720"))
	_draw_shape([
		Vector2(-25, -117), Vector2(23, -119), Vector2(26, -109),
		Vector2(19, -105), Vector2(-23, -105)
	], Color("#d93440"), Color("#782237"))
	draw_line(Vector2(-18, -114), Vector2(17, -115), Color("#ff8b76"), 2.0)
	draw_circle(Vector2(1, -104), 20.0, Color("#b87d68"))
	_draw_shape([
		Vector2(-20, -101), Vector2(-11, -108), Vector2(-1, -105),
		Vector2(9, -108), Vector2(19, -102), Vector2(16, -91),
		Vector2(8, -86), Vector2(-10, -87), Vector2(-18, -92)
	], Color("#202a38"), Color("#101722"))
	if blink_time_left > 0.0:
		draw_line(Vector2(-13, -103), Vector2(-3, -103), Color("#fff0d5"), 2.5, true)
		draw_line(Vector2(4, -103), Vector2(14, -103), Color("#fff0d5"), 2.5, true)
	else:
		_draw_shape([
			Vector2(-12, -106), Vector2(-2, -104), Vector2(-9, -101)
		], Color("#fff0d5"), Color.TRANSPARENT)
		_draw_shape([
			Vector2(3, -104), Vector2(14, -107), Vector2(9, -101)
		], Color("#fff0d5"), Color.TRANSPARENT)
		draw_circle(Vector2(-7 + look_direction * 2.0, -103.5), 1.7, Color("#172230"))
		draw_circle(Vector2(9 + look_direction * 2.0, -103.5), 1.7, Color("#172230"))
	draw_line(Vector2(-15, -110), Vector2(-3, -108), Color("#172230"), 3.0)
	draw_line(Vector2(4, -108), Vector2(17, -111), Color("#172230"), 3.0)

func _draw_shape(points: Array[Vector2], fill: Color, outline: Color) -> void:
	var polygon := PackedVector2Array(points)
	draw_colored_polygon(polygon, fill)
	if outline.a > 0.0:
		var closed := points.duplicate()
		closed.append(points[0])
		draw_polyline(PackedVector2Array(closed), outline, 2.4, true)
