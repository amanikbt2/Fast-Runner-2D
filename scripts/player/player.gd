extends CharacterBody2D
class_name RunnerPlayer

const TEST_PLAYER_ASSET_PACK := false

signal died
signal damaged(health: int)
signal landed

@export var run_speed: float = 285.0
@export var jump_velocity: float = -550.0
@export var gravity: float = 1100.0
@export var max_health: int = 3
@export_range(1, 2, 1) var max_jumps: int = 2
@export var coyote_time: float = 0.14
@export var jump_buffer_time: float = 0.16
var health: int = 3
var invulnerable: float = 0.0
var coyote_left: float = 0.0
var jump_buffer_left: float = 0.0
var jumps_used: int = 0
var speed_multiplier: float = 1.0
var speed_time: float = 0.0
var shield_hits: int = 0
var magnet_time: float = 0.0
var facing: float = 1.0
var run_started: bool = false
var body_color := Color("#e9502b")
var visual: Node2D
var blinking: bool = false
var run_animation_time: float = 0.0
var art_scale: float = 1.0
var character_sprite: AnimatedSprite2D
var current_character_animation: String = ""

func _ready() -> void:
	health = max_health
	_build_visual()

func _physics_process(delta: float) -> void:
	if not run_started:
		velocity = Vector2.ZERO
		return
	if invulnerable > 0.0: invulnerable -= delta
	if magnet_time > 0.0: magnet_time -= delta
	if speed_time > 0.0:
		speed_time -= delta
		if speed_time <= 0.0: speed_multiplier = 1.0
	if not is_on_floor():
		velocity.y += gravity * delta
		coyote_left = maxf(0.0, coyote_left - delta)
	else:
		if velocity.y > 0.0:
			landed.emit()
			get_node("/root/AudioManager").play_tone(250.0, 0.045)
		velocity.y = 0.0
		coyote_left = coyote_time
		jumps_used = 0
	if Input.is_action_just_pressed("jump"):
		jump_buffer_left = jump_buffer_time
	else:
		jump_buffer_left = maxf(0.0, jump_buffer_left - delta)
	if jump_buffer_left > 0.0 and (is_on_floor() or coyote_left > 0.0 or jumps_used < max_jumps):
		var is_double_jump := jumps_used > 0
		velocity.y = jump_velocity
		jump_buffer_left = 0.0
		coyote_left = 0.0
		jumps_used += 1
		get_node("/root/AudioManager").play_tone(520.0 if is_double_jump else 390.0, 0.07)
	elif Input.is_action_just_released("jump") and velocity.y < -150.0:
		velocity.y *= 0.55
	var move_direction := Input.get_axis("ui_left", "ui_right")
	var target_speed := move_direction * run_speed * speed_multiplier
	var horizontal_acceleration := 2200.0 if move_direction == 0.0 else (1800.0 if is_on_floor() else 1400.0)
	velocity.x = move_toward(velocity.x, target_speed, horizontal_acceleration * delta)
	if move_direction != 0.0:
		facing = signf(move_direction)
	move_and_slide()
	if magnet_time > 0.0:
		for item in get_tree().get_nodes_in_group("world_objects"):
			if item is WorldObject and item.kind == "coin" and item.global_position.distance_to(global_position) < 155.0:
				item.global_position = item.global_position.move_toward(global_position, 420.0 * delta)
	if visual:
		var is_running := absf(velocity.x) > 5.0 and is_on_floor()
		if is_running:
			run_animation_time += delta
		var run_phase := run_animation_time * 14.0
		var run_bob := -absf(sin(run_phase)) * 2.0 if is_running else 0.0
		visual.position.y = run_bob - 25.0 * (art_scale - 1.0)
		var visual_facing := facing if not character_sprite else 1.0
		var vertical_squash := 0.9 if invulnerable > 0.8 else 1.0
		visual.scale = Vector2(visual_facing, vertical_squash) * art_scale
		if invulnerable > 0.8:
			visual.rotation = facing * 0.16
		elif not is_on_floor():
			visual.rotation = facing * (-0.08 if velocity.y < 0.0 else 0.1)
		else:
			visual.rotation = 0.0
		blinking = invulnerable > 0.0 and int(Time.get_ticks_msec() / 90) % 2 == 0
		visual.modulate.a = 0.38 if blinking else 1.0
		var shield_ring := visual.get_node_or_null("ShieldRing") as Line2D
		if shield_ring: shield_ring.visible = shield_hits > 0
		var speed_trail := visual.get_node_or_null("SpeedTrail") as Line2D
		if speed_trail: speed_trail.visible = speed_time > 0.0
		for limb in visual.get_children():
			if limb is Line2D and String(limb.name).begins_with("Leg"):
				var side := -1.0 if String(limb.name).ends_with("Left") else 1.0
				if not is_on_floor():
					var tuck := -1.0 if velocity.y < 0.0 else 1.0
					limb.points = PackedVector2Array([Vector2(side * 6.0, 11.0), Vector2(side * 8.0, 16.0), Vector2(side * (7.0 + tuck * 3.0), 19.0)])
				else:
					var leg_phase := run_phase + (PI if side > 0.0 else 0.0)
					var swing := sin(leg_phase) * 6.0 if is_running else 0.0
					var lift := maxf(0.0, cos(leg_phase)) * 2.0 if is_running else 0.0
					limb.points = PackedVector2Array([
						Vector2(side * 6.0, 11.0),
						Vector2(side * 7.0 + swing * 0.45, 18.0 - lift),
						Vector2(side * 7.0 + swing, 22.0 - lift)
					])
		if character_sprite:
			_update_test_character_animation()

func take_damage(amount: int = 1) -> void:
	if invulnerable > 0.0: return
	if shield_hits > 0:
		shield_hits -= 1
		invulnerable = 0.65
		return
	health -= amount
	invulnerable = 1.1
	get_node("/root/AudioManager").play_tone(150.0, 0.16)
	damaged.emit(health)
	if health <= 0: died.emit()

func activate_powerup(kind: String, duration: float = 6.0) -> void:
	match kind:
		"shield": shield_hits = 1
		"speed":
			speed_multiplier = 1.35
			speed_time = duration
		"magnet": magnet_time = duration

func begin_run() -> void:
	run_started = true

func reset_player(start_position: Vector2) -> void:
	health = max_health
	run_started = false
	invulnerable = 0.0
	velocity = Vector2.ZERO
	jumps_used = 0
	position = start_position
	speed_multiplier = 1.0
	speed_time = 0.0
	shield_hits = 0
	magnet_time = 0.0

func _build_visual() -> void:
	visual = Node2D.new()
	visual.name = "VisualRoot"
	add_child(visual)
	if TEST_PLAYER_ASSET_PACK:
		_build_test_character_visual()
		var test_shape := CollisionShape2D.new()
		var test_capsule := CapsuleShape2D.new()
		test_capsule.radius = 13.0
		test_capsule.height = 46.0
		test_shape.shape = test_capsule
		test_shape.position.y = -1.0
		add_child(test_shape)
		return
	var shadow := Polygon2D.new()
	shadow.name = "Shadow"
	shadow.polygon = PackedVector2Array([Vector2(-18, 2), Vector2(-12, -2), Vector2(11, -2), Vector2(18, 2), Vector2(11, 5), Vector2(-12, 5)])
	shadow.color = Color(0.08, 0.04, 0.07, 0.55)
	shadow.position.y = 20
	visual.add_child(shadow)
	_add_polygon("ScarfTail", [Vector2(-9, -7), Vector2(-17, -8), Vector2(-29, -3), Vector2(-20, -3), Vector2(-32, 1), Vector2(-15, 0), Vector2(-8, -2)], Color("#db3348"))
	_add_polygon("ScarfTailHighlight", [Vector2(-15, -6), Vector2(-27, -3), Vector2(-18, -4), Vector2(-10, -5)], Color("#ff6670"))
	_add_polygon("BackArm", [Vector2(-10, -5), Vector2(-17, -1), Vector2(-13, 5), Vector2(-6, 1)], Color("#8c2c24"))
	_add_polygon("BackHand", [Vector2(-15, 3), Vector2(-11, 1), Vector2(-8, 5), Vector2(-12, 8)], Color("#e8b9a0"))
	_add_polygon("Body", [Vector2(-11, -9), Vector2(-5, -13), Vector2(6, -12), Vector2(12, -6), Vector2(10, 8), Vector2(6, 13), Vector2(-8, 12), Vector2(-12, 6)], Color("#b63828"))
	_add_polygon("ChestPanel", [Vector2(-5, -10), Vector2(1, -11), Vector2(7, -6), Vector2(4, 3), Vector2(-2, 0)], Color("#ef5735"))
	_add_polygon("Belt", [Vector2(-11, 5), Vector2(10, 4), Vector2(11, 9), Vector2(-10, 10)], Color("#cfaa62"))
	_add_polygon("BeltKnot", [Vector2(0, 5), Vector2(4, 7), Vector2(0, 10), Vector2(-3, 8)], Color("#f0d28d"))
	_add_polygon("FrontArm", [Vector2(7, -7), Vector2(12, -3), Vector2(9, 3), Vector2(4, 0)], Color("#d9482e"))
	_add_polygon("FrontHand", [Vector2(8, 1), Vector2(12, 0), Vector2(14, 4), Vector2(10, 7)], Color("#e8b9a0"))
	_add_ellipse("Hood", Vector2(0, -21), Vector2(16, 16), Color("#172331"))
	# Side profile: the single visible eye and nose point toward the running direction.
	_add_ellipse("FaceWrap", Vector2(5, -19), Vector2(10, 8), Color("#b77867"))
	_add_polygon("Mask", [Vector2(-9, -23), Vector2(-5, -27), Vector2(5, -26), Vector2(11, -23), Vector2(16, -19), Vector2(11, -17), Vector2(7, -14), Vector2(-7, -15), Vector2(-12, -19)], Color("#253848"))
	_add_polygon("VisibleEye", [Vector2(5, -22), Vector2(11, -21), Vector2(7, -19)], Color("#fff1d0"))
	_add_polygon("EyeBrow", [Vector2(3, -24), Vector2(11, -23), Vector2(10, -22), Vector2(4, -22)], Color("#172331"))
	_add_polygon("HoodBand", [Vector2(-13, -25), Vector2(-8, -33), Vector2(4, -36), Vector2(13, -29), Vector2(9, -27), Vector2(3, -31), Vector2(-7, -28)], Color("#253848"))
	_add_polygon("HoodSeam", [Vector2(-8, -29), Vector2(-4, -31), Vector2(-2, -30), Vector2(-6, -28)], Color("#53697a"))
	for offset in [-7.0, 7.0]:
		var limb := Line2D.new()
		limb.name = "LegLeft" if offset < 0.0 else "LegRight"
		limb.width = 7
		limb.default_color = Color("#182331")
		limb.begin_cap_mode = Line2D.LINE_CAP_ROUND
		limb.end_cap_mode = Line2D.LINE_CAP_ROUND
		limb.points = PackedVector2Array([Vector2(offset, 11), Vector2(offset, 18), Vector2(offset, 22)])
		visual.add_child(limb)
	var shield_ring := Line2D.new()
	shield_ring.name = "ShieldRing"
	shield_ring.width = 3.0
	shield_ring.default_color = Color("#65e8e8", 0.85)
	shield_ring.closed = true
	shield_ring.visible = false
	for i in range(25):
		var angle := TAU * float(i) / 24.0
		shield_ring.add_point(Vector2(cos(angle) * 23.0, sin(angle) * 28.0 - 2.0))
	visual.add_child(shield_ring)
	var speed_trail := Line2D.new()
	speed_trail.name = "SpeedTrail"
	speed_trail.width = 4.0
	speed_trail.default_color = Color("#ffb34a", 0.8)
	speed_trail.points = PackedVector2Array([Vector2(-18, -4), Vector2(-31, 1), Vector2(-22, 7)])
	speed_trail.visible = false
	visual.add_child(speed_trail)
	var shape := CollisionShape2D.new()
	var capsule := CapsuleShape2D.new()
	capsule.radius = 13.0
	capsule.height = 46.0
	shape.shape = capsule
	shape.position.y = -1
	add_child(shape)

func _build_test_character_visual() -> void:
	var shadow := Polygon2D.new()
	shadow.name = "Shadow"
	shadow.polygon = PackedVector2Array([Vector2(-18, 2), Vector2(-12, -2), Vector2(11, -2), Vector2(18, 2), Vector2(11, 5), Vector2(-12, 5)])
	shadow.color = Color(0.08, 0.04, 0.07, 0.55)
	shadow.position.y = 20.0
	visual.add_child(shadow)
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	_add_test_animation(frames, "idle", "idle-e.png", Vector2i(48, 64), 4, 4.0, true)
	_add_test_animation(frames, "run", "run-e.png", Vector2i(48, 64), 8, 10.0, true)
	_add_test_animation(frames, "jump", "jump.png", Vector2i(96, 96), 8, 9.0, true)
	_add_test_animation(frames, "death", "deth.png", Vector2i(96, 96), 8, 10.0, false)
	character_sprite = AnimatedSprite2D.new()
	character_sprite.name = "TestPlayerSprite"
	character_sprite.sprite_frames = frames
	character_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	character_sprite.position = Vector2(0.0, -7.0)
	character_sprite.play("idle")
	visual.add_child(character_sprite)
	var shield_ring := Line2D.new()
	shield_ring.name = "ShieldRing"
	shield_ring.width = 3.0
	shield_ring.default_color = Color("#65e8e8", 0.85)
	shield_ring.closed = true
	shield_ring.visible = false
	for i in range(25):
		var angle := TAU * float(i) / 24.0
		shield_ring.add_point(Vector2(cos(angle) * 25.0, sin(angle) * 29.0 - 2.0))
	visual.add_child(shield_ring)
	var speed_trail := Line2D.new()
	speed_trail.name = "SpeedTrail"
	speed_trail.width = 4.0
	speed_trail.default_color = Color("#ffb34a", 0.8)
	speed_trail.points = PackedVector2Array([Vector2(-18, -4), Vector2(-31, 1), Vector2(-22, 7)])
	speed_trail.visible = false
	visual.add_child(speed_trail)

func _add_test_animation(frames: SpriteFrames, animation: String, filename: String, frame_size: Vector2i, frame_count: int, fps: float, looping: bool) -> void:
	var path := "res://assets/testing/player-pack/player0/%s" % filename
	var strip := load(path) as Texture2D
	if strip == null:
		push_warning("Could not load test character animation: " + path)
		return
	frames.add_animation(animation)
	frames.set_animation_speed(animation, fps)
	frames.set_animation_loop(animation, looping)
	for frame_index in range(frame_count):
		var atlas := AtlasTexture.new()
		atlas.atlas = strip
		atlas.region = Rect2(frame_index * frame_size.x, 0, frame_size.x, frame_size.y)
		frames.add_frame(animation, atlas)

func _update_test_character_animation() -> void:
	var animation := "idle"
	if health <= 0:
		animation = "death"
	elif not is_on_floor():
		animation = "jump"
	elif run_started and absf(velocity.x) > 5.0:
		animation = "run"
	var animation_key := animation + ("_w" if facing < 0.0 else "_e") if animation in ["idle", "run"] else animation
	if animation_key == current_character_animation:
		return
	current_character_animation = animation_key
	if animation == "idle" or animation == "run":
		var direction_suffix := "e.png" if facing >= 0.0 else "w.png"
		var filename := "idle-%s" % direction_suffix if animation == "idle" else "run-%s" % direction_suffix
		var frame_size := Vector2i(48, 64)
		var frame_count := 4 if animation == "idle" else 8
		var fps := 4.0 if animation == "idle" else 10.0
		var strip := load("res://assets/testing/player-pack/player0/%s" % filename) as Texture2D
		if strip:
			var frames := character_sprite.sprite_frames
			frames.remove_animation(animation)
			_add_test_animation(frames, animation, filename, frame_size, frame_count, fps, true)
	character_sprite.play(animation)
	character_sprite.flip_h = facing < 0.0 and animation in ["jump", "death"]

func _add_polygon(node_name: String, points: Array[Vector2], color: Color) -> Polygon2D:
	var polygon := Polygon2D.new()
	polygon.name = node_name
	polygon.polygon = PackedVector2Array(points)
	polygon.color = color
	visual.add_child(polygon)
	return polygon

func _add_ellipse(node_name: String, center: Vector2, radius: Vector2, color: Color) -> void:
	var poly := Polygon2D.new()
	poly.name = node_name
	var points := PackedVector2Array()
	for i in range(16):
		var angle := TAU * float(i) / 16.0
		points.append(Vector2(cos(angle) * radius.x, sin(angle) * radius.y))
	poly.polygon = points
	poly.position = center
	poly.color = color
	visual.add_child(poly)
