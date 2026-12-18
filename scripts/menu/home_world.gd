extends Control

const TREE := preload("res://assets/Custom_Assets/Home_Assets/Vibrant Fantasy Canopy Tree Asset.png")
const PALM := preload("res://assets/Custom_Assets/Home_Assets/Colorful Tropical Palm Tree Asset (1).png")
const FOLIAGE := preload("res://assets/Custom_Assets/Home_Assets/Tropical Jungle Foliage Cluster.png")
const WATERFALL := preload("res://assets/Custom_Assets/Home_Assets/Dramatic Cascading Waterfall Asset.png")
const VOLCANO := preload("res://assets/Custom_Assets/Home_Assets/Dramatic Erupting Volcano Asset.png")
const SMOKE := preload("res://assets/Custom_Assets/Home_Assets/Volcanic Smoke and Embers Cloud.png")
const SCREEN_SIZE := Vector2(1280.0, 720.0)

func _ready() -> void:
	_build_world()

func _sprite(texture: Texture2D, rect: Rect2, alpha: float = 1.0) -> TextureRect:
	var sprite := TextureRect.new()
	sprite.texture = texture
	sprite.position = rect.position
	sprite.size = rect.size
	sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sprite.modulate.a = alpha
	add_child(sprite)
	return sprite

func _build_world() -> void:
	# The existing menu artwork stays underneath so all button art and hit areas remain unchanged.
	# These transparent environmental assets add depth and slow ambient movement around it.
	var far_smoke := _sprite(SMOKE, Rect2(830, 75, 300, 190), 0.26)
	var volcano := _sprite(VOLCANO, Rect2(885, 70, 300, 300), 0.22)
	var waterfall_left := _sprite(WATERFALL, Rect2(35, 305, 205, 185), 0.33)
	var waterfall_right := _sprite(WATERFALL, Rect2(1030, 315, 210, 185), 0.30)
	var palm_left := _sprite(PALM, Rect2(-65, 235, 255, 330), 0.90)
	var canopy_right := _sprite(TREE, Rect2(990, 300, 350, 265), 0.82)
	var foliage_left := _sprite(FOLIAGE, Rect2(-75, 440, 365, 205), 0.88)
	var foliage_right := _sprite(FOLIAGE, Rect2(1000, 438, 360, 210), 0.88)
	var volcano_glow := ColorRect.new()
	volcano_glow.position = Vector2(965, 215)
	volcano_glow.size = Vector2(105, 74)
	volcano_glow.color = Color(1.0, 0.32, 0.035, 0.055)
	volcano_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(volcano_glow)
	_oscillate(far_smoke, "position", Vector2(830, 75), Vector2(875, 68), 27.0)
	_oscillate(volcano, "modulate", Color(1, 0.84, 0.72, 0.18), Color(1, 1, 0.9, 0.34), 1.3)
	_oscillate(waterfall_left, "position", Vector2(35, 305), Vector2(35, 310), 1.25)
	_oscillate(waterfall_right, "position", Vector2(1030, 315), Vector2(1030, 309), 1.05)
	_oscillate(palm_left, "rotation", deg_to_rad(-1.2), deg_to_rad(1.2), 3.4)
	_oscillate(canopy_right, "rotation", deg_to_rad(1.0), deg_to_rad(-1.0), 3.1)
	_oscillate(foliage_left, "position", Vector2(-75, 440), Vector2(-75, 435), 2.1)
	_oscillate(foliage_right, "position", Vector2(1000, 438), Vector2(1000, 443), 2.4)
	_oscillate(volcano_glow, "modulate", Color(1, 1, 1, 0.4), Color(1, 0.72, 0.32, 1), 1.6)

func _oscillate(target: Object, property: NodePath, first: Variant, second: Variant, duration: float) -> void:
	var tween := create_tween().set_loops()
	tween.tween_property(target, property, second, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(target, property, first, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
