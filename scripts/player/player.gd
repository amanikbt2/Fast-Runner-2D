extends CharacterBody2D
class_name RunnerPlayer

signal died
signal damaged(health: int)
signal landed

@export var run_speed: float = 285.0
@export var jump_velocity: float = -520.0
@export var gravity: float = 1100.0
@export var max_health: int = 3
@export var coyote_time: float = 0.12
@export var jump_buffer_time: float = 0.14
var health: int = 3
var invulnerable: float = 0.0
var coyote_left: float = 0.0
var jump_buffer_left: float = 0.0
var speed_multiplier: float = 1.0
var speed_time: float = 0.0
var shield_hits: int = 0
var magnet_time: float = 0.0
var facing: float = 1.0
var body_color := Color("#e9502b")
var visual: Node2D
var blinking: bool = false

func _ready() -> void:
	health = max_health
	_build_visual()

func _physics_process(delta: float) -> void:
	if invulnerable > 0.0: invulnerable -= delta
	if magnet_time > 0.0: magnet_time -= delta
	if speed_time > 0.0:
		speed_time -= delta
		if speed_time <= 0.0: speed_multiplier = 1.0
	if not is_on_floor():
		velocity.y += gravity * delta
		coyote_left = maxf(0.0, coyote_left - delta)
	else:
		if velocity.y > 0.0: landed.emit()
		velocity.y = 0.0
		coyote_left = coyote_time
	if Input.is_action_just_pressed("jump"):
		jump_buffer_left = jump_buffer_time
	else:
		jump_buffer_left = maxf(0.0, jump_buffer_left - delta)
	if jump_buffer_left > 0.0 and (is_on_floor() or coyote_left > 0.0):
		velocity.y = jump_velocity
		jump_buffer_left = 0.0
		coyote_left = 0.0
		get_node("/root/AudioManager").play_tone(390.0, 0.07)
	elif Input.is_action_just_released("jump") and velocity.y < -150.0:
		velocity.y *= 0.55
	velocity.x = run_speed * speed_multiplier
	move_and_slide()
	if magnet_time > 0.0:
		for item in get_tree().get_nodes_in_group("world_objects"):
			if item is WorldObject and item.kind == "coin" and item.global_position.distance_to(global_position) < 155.0:
				item.global_position = item.global_position.move_toward(global_position, 420.0 * delta)
	if visual:
		var run_phase := Time.get_ticks_msec() * 0.018
		visual.position.y = -absf(sin(run_phase)) * (2.0 if is_on_floor() else 0.0)
		visual.scale.x = facing
		blinking = invulnerable > 0.0 and int(Time.get_ticks_msec() / 90) % 2 == 0
		visual.modulate.a = 0.38 if blinking else 1.0
		var shield_ring := visual.get_node_or_null("ShieldRing") as Line2D
		if shield_ring: shield_ring.visible = shield_hits > 0
		var speed_trail := visual.get_node_or_null("SpeedTrail") as Line2D
		if speed_trail: speed_trail.visible = speed_time > 0.0
		for limb in visual.get_children():
			if limb is Line2D and String(limb.name).begins_with("Leg"):
				var swing := sin(run_phase) * 5.0 if is_on_floor() else 0.0
				var side := -1.0 if String(limb.name).ends_with("Left") else 1.0
				limb.points = PackedVector2Array([Vector2(side * 7, 13), Vector2(side * 7 + swing, 21), Vector2(side * 8 - swing, 23)])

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

func reset_player(start_position: Vector2) -> void:
	health = max_health
	invulnerable = 0.0
	velocity = Vector2.ZERO
	position = start_position
	speed_multiplier = 1.0
	speed_time = 0.0
	shield_hits = 0
	magnet_time = 0.0

func _build_visual() -> void:
	visual = Node2D.new()
	visual.name = "VisualRoot"
	add_child(visual)
	var shadow := Polygon2D.new()
	shadow.name = "Shadow"
	shadow.polygon = PackedVector2Array([Vector2(-18, 2), Vector2(-12, -2), Vector2(11, -2), Vector2(18, 2), Vector2(11, 5), Vector2(-12, 5)])
	shadow.color = Color(0.08, 0.04, 0.07, 0.55)
	shadow.position.y = 20
	visual.add_child(shadow)
	_add_ellipse("Body", Vector2(0, 2), Vector2(15, 20), Color("#d84b28"))
	_add_ellipse("Head", Vector2(0, -19), Vector2(15, 15), Color("#ffc48a"))
	_add_ellipse("Hair", Vector2(-1, -28), Vector2(16, 8), Color("#352330"))
	_add_ellipse("Eye", Vector2(6, -20), Vector2(2.4, 3.7), Color("#fff9df"))
	_add_ellipse("Pupil", Vector2(7, -20), Vector2(1.1, 2), Color("#25202b"))
	var scarf := Polygon2D.new()
	scarf.name = "Scarf"
	scarf.polygon = PackedVector2Array([Vector2(-11, -6), Vector2(-2, -3), Vector2(-18, 2), Vector2(-30, -2), Vector2(-18, -1), Vector2(-28, -8)])
	scarf.color = Color("#ffb22d")
	visual.add_child(scarf)
	for offset in [-8.0, 7.0]:
		var limb := Line2D.new()
		limb.name = "LegLeft" if offset < 0.0 else "LegRight"
		limb.width = 5
		limb.default_color = Color("#292333")
		limb.points = PackedVector2Array([Vector2(offset, 14), Vector2(offset + 3, 23), Vector2(offset + 8, 24)])
		visual.add_child(limb)
	for offset in [-1.0, 1.0]:
		var arm := Line2D.new()
		arm.name = "ArmLeft" if offset < 0.0 else "ArmRight"
		arm.width = 4
		arm.default_color = Color("#ffc48a")
		arm.points = PackedVector2Array([Vector2(offset * 9, -5), Vector2(offset * 15, 2), Vector2(offset * 17, 5)])
		visual.add_child(arm)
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
