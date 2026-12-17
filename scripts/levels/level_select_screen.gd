extends Control

signal back_requested
signal home_requested
signal play_level_requested(level_id: int)

const BACKGROUND := preload("res://assets/backgrounds/world1_level_select.png")
const DESIGN_SIZE := Vector2(638.0, 480.0)
const CHECKPOINT_CENTERS := [
	Vector2(137, 123), Vector2(258, 123), Vector2(378, 123),
	Vector2(498, 123), Vector2(137, 244)
]
const CHECKPOINT_SIZE := Vector2(94, 104)

var levels: Array[LevelData] = []
var save_manager: Node
var artwork: TextureRect
var checkpoint_buttons: Array[Button] = []

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(_layout)

func configure(level_data: Array[LevelData], progress_source: Node) -> void:
	levels = level_data
	save_manager = progress_source
	_build_screen()
	_layout()

func _build_screen() -> void:
	for child in get_children():
		child.queue_free()
	checkpoint_buttons.clear()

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
	add_child(artwork)

	for index in range(mini(levels.size(), CHECKPOINT_CENTERS.size())):
		var level: LevelData = levels[index]
		var level_id := level.level_id
		var unlocked: bool = level_id <= int(save_manager.unlocked_level)
		var checkpoint := _hotspot()
		checkpoint.name = "Level_%02d_Hotspot" % level_id
		checkpoint.tooltip_text = level.title if unlocked else "Complete the previous level to unlock"
		checkpoint.pressed.connect(func():
			if level_id <= int(save_manager.unlocked_level):
				play_level_requested.emit(level_id)
			else:
				_toast("COMPLETE LEVEL %d TO UNLOCK" % (level_id - 1))
		)
		add_child(checkpoint)
		checkpoint_buttons.append(checkpoint)

	# The supplied artwork includes extra numbered tiles; keep them visibly inert
	# until World 1 has matching gameplay data.
	var placeholder_centers := [Vector2(258, 244), Vector2(378, 244), Vector2(498, 244), Vector2(137, 363)]
	for index in range(placeholder_centers.size()):
		var placeholder := _hotspot()
		placeholder.name = "FutureLevel_%02d_Hotspot" % (index + 6)
		placeholder.pressed.connect(func(): _toast("LEVELS 6–9 COMING SOON"))
		add_child(placeholder)
		checkpoint_buttons.append(placeholder)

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
		var source_center: Vector2 = CHECKPOINT_CENTERS[index] if index < CHECKPOINT_CENTERS.size() else [Vector2(258, 244), Vector2(378, 244), Vector2(498, 244), Vector2(137, 363)][index - CHECKPOINT_CENTERS.size()]
		var center: Vector2 = image_offset + source_center * fit_scale
		var dimensions := CHECKPOINT_SIZE * fit_scale
		checkpoint_buttons[index].position = center - dimensions * 0.5
		checkpoint_buttons[index].size = dimensions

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
