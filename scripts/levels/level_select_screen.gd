extends Control

signal back_requested
signal home_requested
signal play_level_requested(level_id: int)

const BACKGROUND := preload("res://assets/backgrounds/world1_level_select.png")
const DESIGN_SIZE := Vector2(638.0, 480.0)
const CHECKPOINT_CENTERS := [
	Vector2(137, 123), Vector2(258, 123), Vector2(378, 123),
	Vector2(498, 123), Vector2(137, 244), Vector2(258, 244),
	Vector2(378, 244), Vector2(498, 244), Vector2(137, 363),
	Vector2(258, 363), Vector2(378, 363), Vector2(498, 363)
]
const CHECKPOINT_SIZE := Vector2(102, 108)

var levels: Array[LevelData] = []
var save_manager: Node
var artwork: TextureRect
var checkpoint_buttons: Array[Button] = []
var star_labels: Array[Array] = []

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(_layout)

func configure(level_data: Array[LevelData], progress_source: Node) -> void:
	levels = level_data
	save_manager = progress_source
	_build_screen()
	_layout()
	_animate_checkpoints()

func _build_screen() -> void:
	for child in get_children():
		child.queue_free()
	checkpoint_buttons.clear()
	star_labels.clear()

	var side_fill := TextureRect.new()
	side_fill.name = "LandscapeSideFill"
	side_fill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	side_fill.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	side_fill.stretch_mode = TextureRect.STRETCH_SCALE
	var side_gradient := Gradient.new()
	side_gradient.colors = PackedColorArray([Color("#16c9b8"), Color("#257e36")])
	var side_gradient_texture := GradientTexture2D.new()
	side_gradient_texture.gradient = side_gradient
	side_gradient_texture.width = 2
	side_gradient_texture.height = 256
	side_gradient_texture.fill_from = Vector2(0.5, 0.0)
	side_gradient_texture.fill_to = Vector2(0.5, 1.0)
	side_fill.texture = side_gradient_texture
	side_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(side_fill)

	artwork = TextureRect.new()
	artwork.name = "ExactLevelSelectArtwork"
	artwork.texture = BACKGROUND
	artwork.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	artwork.stretch_mode = TextureRect.STRETCH_SCALE
	artwork.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not levels.is_empty():
		var tints := [Color.WHITE, Color("#fff0d5"), Color("#e3f5ff"), Color("#e5f5dc"), Color("#eee4ff")]
		artwork.modulate = tints[levels[0].world_id - 1]
	add_child(artwork)

	# Cover the tiles printed in the reference backdrop with independent controls.
	# World 1 has five playable stages; the remaining art tiles stay locked.
	for index in range(CHECKPOINT_CENTERS.size()):
		var level_id := index + 1
		var level_data_item: LevelData = levels[index] if index < levels.size() else null
		var checkpoint := _make_checkpoint(level_id, level_data_item)
		checkpoint.name = "Level_%02d_Hotspot" % level_id
		add_child(checkpoint)
		checkpoint_buttons.append(checkpoint)

	# The image's green arrow and previous-page arrow both return to World Select.
	var back := _hotspot()
	back.name = "BackHotspot"
	back.pressed.connect(func(): back_requested.emit())
	add_child(back)
	var previous_page := _hotspot()
	previous_page.name = "PreviousPageHotspot"
	previous_page.pressed.connect(func(): back_requested.emit())
	add_child(previous_page)
	var next_page := _hotspot()
	next_page.name = "NextPageHotspot"
	next_page.pressed.connect(func(): _toast("MORE LEVELS COMING SOON"))
	add_child(next_page)

func _hotspot() -> Button:
	var button := Button.new()
	button.text = ""
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	for style_name in ["normal", "hover", "pressed", "focus", "disabled"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color(1.0, 1.0, 1.0, 0.0)
		style.border_color = Color(1.0, 1.0, 1.0, 0.0)
		style.set_border_width_all(0)
		button.add_theme_stylebox_override(style_name, style)
	return button

func _make_checkpoint(level_id: int, level_data_item: LevelData) -> Button:
	var playable := level_data_item != null
	var global_level_id := level_data_item.global_level_id if playable else 0
	var unlocked := playable and global_level_id <= int(save_manager.unlocked_level)
	var completed: bool = playable and save_manager.completed.has(global_level_id)
	var button := Button.new()
	button.text = ""
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	button.tooltip_text = level_data_item.title if unlocked else ("Complete level %d to unlock" % (level_id - 1) if playable else "More levels coming soon")
	var fill := Color("#168cae") if unlocked else (Color("#465a67") if playable else Color("#374550"))
	var edge := Color("#ffd35d") if unlocked and not completed else (Color("#72eafa") if unlocked else Color("#82949a"))
	if completed:
		fill = Color("#167ca3")
	for style_name in ["normal", "hover", "pressed", "focus"]:
		var style := StyleBoxFlat.new()
		style.bg_color = fill.lightened(0.17) if style_name == "hover" else (fill.darkened(0.15) if style_name == "pressed" else fill)
		style.border_color = edge
		style.set_border_width_all(4 if unlocked else 3)
		style.set_corner_radius_all(18)
		style.shadow_color = Color(edge, 0.38 if unlocked else 0.18)
		style.shadow_size = 7 if unlocked else 3
		style.shadow_offset = Vector2(0, 3)
		style.content_margin_left = 5
		style.content_margin_right = 5
		style.content_margin_top = 3
		style.content_margin_bottom = 3
		button.add_theme_stylebox_override(style_name, style)
	button.add_theme_color_override("font_color", Color.WHITE)
	button.set_meta("pulse", unlocked and not completed and global_level_id == int(save_manager.unlocked_level))
	button.pressed.connect(_on_checkpoint_pressed.bind(global_level_id, level_id, playable))

	var number := Label.new()
	number.name = "LevelNumber"
	number.text = str(level_id)
	number.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	number.anchor_bottom = 0.72
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	number.mouse_filter = Control.MOUSE_FILTER_IGNORE
	number.add_theme_color_override("font_color", Color("#effdff") if unlocked else Color("#9cabb1"))
	number.add_theme_color_override("font_outline_color", Color("#124968") if unlocked else Color("#26313a"))
	number.add_theme_constant_override("outline_size", 4)
	number.add_theme_color_override("font_shadow_color", Color("#10202d"))
	number.add_theme_constant_override("shadow_offset_y", 3)
	button.add_child(number)

	if playable and not unlocked:
		_add_lock_icon(button)

	var stars_for_level := int(save_manager.best_stars.get(str(global_level_id), 0)) if playable else 0
	var level_stars: Array[Label] = []
	for star_index in range(3):
		var star := Label.new()
		star.name = "EarnedStar_%d" % star_index
		star.text = "★" if star_index < stars_for_level else "☆"
		star.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		star.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		star.anchor_left = 0.08 + float(star_index) * 0.28
		star.anchor_right = star.anchor_left + 0.26
		star.anchor_top = 0.73
		star.anchor_bottom = 0.98
		star.mouse_filter = Control.MOUSE_FILTER_IGNORE
		star.add_theme_color_override("font_color", Color("#ffe05a") if star_index < stars_for_level else Color("#83919b"))
		star.add_theme_color_override("font_outline_color", Color("#5b3b2b"))
		star.add_theme_constant_override("outline_size", 2)
		button.add_child(star)
		level_stars.append(star)
	star_labels.append(level_stars)
	return button

func _add_lock_icon(button: Button) -> void:
	var shackle := Panel.new()
	shackle.name = "LockShackle"
	shackle.position = Vector2(42, 55)
	shackle.size = Vector2(18, 20)
	shackle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shackle_style := StyleBoxFlat.new()
	shackle_style.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	shackle_style.border_color = Color("#d1dce0")
	shackle_style.set_border_width_all(3)
	shackle_style.set_corner_radius_all(8)
	shackle.add_theme_stylebox_override("panel", shackle_style)
	button.add_child(shackle)
	var lock_body := Panel.new()
	lock_body.name = "LockBody"
	lock_body.position = Vector2(40, 65)
	lock_body.size = Vector2(22, 17)
	lock_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var body_style := StyleBoxFlat.new()
	body_style.bg_color = Color("#d3e1e5")
	body_style.border_color = Color("#566875")
	body_style.set_border_width_all(2)
	body_style.set_corner_radius_all(4)
	lock_body.add_theme_stylebox_override("panel", body_style)
	button.add_child(lock_body)
	var keyhole := Label.new()
	keyhole.name = "LockKeyhole"
	keyhole.text = "•"
	keyhole.position = Vector2(43, 63)
	keyhole.size = Vector2(16, 19)
	keyhole.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	keyhole.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	keyhole.mouse_filter = Control.MOUSE_FILTER_IGNORE
	keyhole.add_theme_font_size_override("font_size", 15)
	keyhole.add_theme_color_override("font_color", Color("#263746"))
	button.add_child(keyhole)

func _on_checkpoint_pressed(global_level_id: int, local_level_id: int, playable: bool) -> void:
	if not playable:
		_toast("LEVELS 6–12 COMING SOON")
	elif global_level_id <= int(save_manager.unlocked_level):
		play_level_requested.emit(global_level_id)
	else:
		_toast("COMPLETE LEVEL %d TO UNLOCK" % (local_level_id - 1))

func _animate_checkpoints() -> void:
	for index in range(checkpoint_buttons.size()):
		var button := checkpoint_buttons[index]
		button.pivot_offset = button.size * 0.5
		button.modulate.a = 0.0
		button.scale = Vector2(0.72, 0.72)
		var pop := create_tween()
		pop.tween_interval(float(index) * 0.035)
		pop.tween_property(button, "modulate:a", 1.0, 0.12)
		pop.parallel().tween_property(button, "scale", Vector2(1.08, 1.08), 0.19).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		pop.tween_property(button, "scale", Vector2.ONE, 0.13).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		if bool(button.get_meta("pulse", false)):
			var pulse := create_tween().set_loops()
			pulse.tween_interval(1.0)
			pulse.tween_property(button, "scale", Vector2(1.045, 1.045), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			pulse.tween_property(button, "scale", Vector2.ONE, 0.34).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		var level_stars: Array = star_labels[index]
		for star_index in range(level_stars.size()):
			var star: Label = level_stars[star_index]
			if star.text == "★":
				star.pivot_offset = star.size * 0.5
				var shine := create_tween().set_loops()
				shine.tween_interval(float(star_index) * 0.2)
				shine.tween_property(star, "scale", Vector2(1.22, 1.22), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				shine.tween_property(star, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _layout() -> void:
	if not is_node_ready() or not is_instance_valid(save_manager) or levels.is_empty():
		return
	var viewport_size := get_viewport_rect().size
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return
	var fit_scale := minf(viewport_size.x / DESIGN_SIZE.x, viewport_size.y / DESIGN_SIZE.y)
	var image_size := DESIGN_SIZE * fit_scale
	var image_offset := (viewport_size - image_size) * 0.5
	var side_fill := get_node_or_null("LandscapeSideFill") as Control
	if side_fill:
		side_fill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	artwork.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	artwork.position = image_offset
	artwork.size = image_size

	for index in range(checkpoint_buttons.size()):
		var source_center: Vector2 = CHECKPOINT_CENTERS[index]
		var center: Vector2 = image_offset + source_center * fit_scale
		var dimensions := CHECKPOINT_SIZE * fit_scale
		var button := checkpoint_buttons[index]
		button.position = center - dimensions * 0.5
		button.size = dimensions
		button.pivot_offset = dimensions * 0.5
		var number := button.get_node("LevelNumber") as Label
		number.add_theme_font_size_override("font_size", roundi(42.0 * fit_scale))
		for star in star_labels[index]:
			(star as Label).add_theme_font_size_override("font_size", roundi(17.0 * fit_scale))
		var shackle := button.get_node_or_null("LockShackle") as Control
		if shackle:
			shackle.position = Vector2(42, 55) * fit_scale
			shackle.size = Vector2(18, 20) * fit_scale
		var lock_body := button.get_node_or_null("LockBody") as Control
		if lock_body:
			lock_body.position = Vector2(40, 65) * fit_scale
			lock_body.size = Vector2(22, 17) * fit_scale
		var keyhole := button.get_node_or_null("LockKeyhole") as Label
		if keyhole:
			keyhole.position = Vector2(43, 63) * fit_scale
			keyhole.size = Vector2(16, 19) * fit_scale
			keyhole.add_theme_font_size_override("font_size", roundi(15.0 * fit_scale))

	var back := get_node_or_null("BackHotspot") as Button
	if back:
		_place_hotspot(back, Vector2(584, 47), Vector2(66, 66), image_offset, fit_scale)
	var previous_page := get_node_or_null("PreviousPageHotspot") as Button
	if previous_page:
		_place_hotspot(previous_page, Vector2(44, 248), Vector2(58, 74), image_offset, fit_scale)
	var next_page := get_node_or_null("NextPageHotspot") as Button
	if next_page:
		_place_hotspot(next_page, Vector2(594, 248), Vector2(58, 74), image_offset, fit_scale)

func _place_hotspot(button: Control, center: Vector2, dimensions: Vector2, offset: Vector2, scale: float) -> void:
	var size_scaled := dimensions * scale
	button.position = offset + center * scale - size_scaled * 0.5
	button.size = size_scaled

func _label(text_value: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text_value
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color("#311822"))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 3)
	return label

func _toast(message: String) -> void:
	var toast := _label(message, 20, Color.WHITE)
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	toast.position = Vector2(0, size.y * 0.9)
	toast.size = Vector2(size.x, 42)
	add_child(toast)
	var toast_ref: WeakRef = weakref(toast)
	var timer := get_tree().create_timer(1.3)
	timer.timeout.connect(func():
		var live_toast := toast_ref.get_ref() as Label
		if is_instance_valid(live_toast):
			live_toast.queue_free()
	)
