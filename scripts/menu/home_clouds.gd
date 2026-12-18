extends Control

const SKY_SIZE := Vector2(1280.0, 720.0)
const SKY_LIMIT_Y := 320.0
const CLOUD_PUFFS: Array[Vector4] = [
	Vector4(0.19, 0.58, 0.18, 0.30), Vector4(0.35, 0.40, 0.19, 0.38),
	Vector4(0.52, 0.35, 0.21, 0.42), Vector4(0.69, 0.45, 0.20, 0.35),
	Vector4(0.83, 0.61, 0.16, 0.27), Vector4(0.38, 0.64, 0.21, 0.27),
	Vector4(0.59, 0.65, 0.23, 0.30)
]

var rng := RandomNumberGenerator.new()
var cloud_texture: Texture2D
var clouds: Array[Dictionary] = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	rng.randomize()
	cloud_texture = _make_cloud_texture()
	for index in range(5):
		var cloud := Sprite2D.new()
		cloud.name = "DriftingCloud%d" % (index + 1)
		cloud.texture = cloud_texture
		cloud.centered = true
		cloud.z_index = 0
		add_child(cloud)
		clouds.append({"sprite": cloud, "direction": Vector2.ZERO, "speed": 0.0, "fade": 1.0})
		_spawn_cloud(clouds[index], true)

func _process(delta: float) -> void:
	var scale_factor := Vector2(size.x / SKY_SIZE.x, size.y / SKY_SIZE.y)
	for cloud in clouds:
		var sprite := cloud["sprite"] as Sprite2D
		sprite.position += cloud["direction"] * float(cloud["speed"]) * delta * scale_factor
		var margin := 175.0 * maxf(sprite.scale.x, sprite.scale.y)
		var too_far := (
			sprite.position.x < -margin
			or sprite.position.x > size.x + margin
			or sprite.position.y < -margin
			or sprite.position.y > SKY_LIMIT_Y * scale_factor.y + margin
		)
		if too_far:
			_spawn_cloud(cloud, false)
		else:
			var edge_distance := minf(sprite.position.x, size.x - sprite.position.x)
			edge_distance = minf(edge_distance, sprite.position.y)
			edge_distance = minf(edge_distance, SKY_LIMIT_Y * scale_factor.y - sprite.position.y)
			var fade_distance := 100.0 * maxf(scale_factor.x, scale_factor.y)
			cloud["fade"] = clampf(edge_distance / fade_distance, 0.0, 1.0)
			sprite.modulate.a = float(cloud["opacity"]) * float(cloud["fade"])

func _spawn_cloud(cloud: Dictionary, initial: bool) -> void:
	var sprite := cloud["sprite"] as Sprite2D
	var chosen_scale := rng.randf_range(0.36, 0.82)
	sprite.scale = Vector2(chosen_scale * rng.randf_range(0.9, 1.3), chosen_scale * rng.randf_range(0.82, 1.05))
	sprite.flip_h = rng.randf() < 0.5
	cloud["opacity"] = rng.randf_range(0.20, 0.36)
	cloud["fade"] = 1.0
	var spawn := Vector2(rng.randf_range(60.0, 1220.0), rng.randf_range(52.0, SKY_LIMIT_Y - 32.0))
	if not initial:
		var edge := rng.randi_range(0, 3)
		match edge:
			0: spawn = Vector2(0.0, rng.randf_range(50.0, SKY_LIMIT_Y))
			1: spawn = Vector2(1280.0, rng.randf_range(50.0, SKY_LIMIT_Y))
			2: spawn = Vector2(rng.randf_range(20.0, 1260.0), 0.0)
			3: spawn = Vector2(rng.randf_range(20.0, 1260.0), SKY_LIMIT_Y)
		var sky_destination := Vector2(rng.randf_range(280.0, 1000.0), rng.randf_range(55.0, SKY_LIMIT_Y - 35.0))
		cloud["direction"] = (sky_destination - spawn).normalized()
	else:
		cloud["direction"] = Vector2(rng.randf_range(-0.8, 0.8), rng.randf_range(-0.35, 0.35)).normalized()
		if cloud["direction"] == Vector2.ZERO:
			cloud["direction"] = Vector2.RIGHT
	cloud["speed"] = rng.randf_range(5.0, 12.0)
	sprite.position = spawn
	sprite.modulate.a = 0.0 if not initial else float(cloud["opacity"])

func _make_cloud_texture() -> Texture2D:
	var image := Image.create(256, 128, false, Image.FORMAT_RGBA8)
	for y in range(128):
		for x in range(256):
			var density := 0.0
			for puff_index in range(CLOUD_PUFFS.size()):
				var puff: Vector4 = CLOUD_PUFFS[puff_index]
				var dx: float = (float(x) / 255.0 - puff.x) / puff.z
				var dy: float = (float(y) / 127.0 - puff.y) / puff.w
				density += exp(-(dx * dx + dy * dy) * 2.2)
			var alpha := 1.0 - exp(-density * 1.05)
			alpha *= smoothstep(0.0, 0.12, float(y) / 127.0)
			var light := clampf(0.93 - float(y) / 127.0 * 0.12, 0.0, 1.0)
			image.set_pixel(x, y, Color(light, light * 0.99, 1.0, alpha))
	return ImageTexture.create_from_image(image)
