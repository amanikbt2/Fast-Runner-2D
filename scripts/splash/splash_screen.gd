extends Control

signal start_requested

var transitioning := false
var title: Label
var glow_title: Label
var subtitle: Label
var start_button: Button

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	modulate.a = 0.0
	_build_splash()
	_animate_splash()

func _build_splash() -> void:
	var backdrop := Control.new()
	backdrop.name = "VolcanicBackdrop"
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.set_script(load("res://scripts/splash/splash_background.gd"))
	backdrop.z_index = -1
	add_child(backdrop)

	glow_title = _make_label("FAST RUNNER", 92, Color("#ff8a26"))
	glow_title.name = "LogoGlow"
	glow_title.add_theme_constant_override("outline_size", 0)
	glow_title.modulate.a = 0.0
	_set_box(glow_title, 0.04, 0.30, 0.96, 0.52)
	add_child(glow_title)

	title = _make_label("FAST RUNNER", 92, Color("#fff2d4"))
	title.name = "GameTitle"
	title.add_theme_color_override("font_outline_color", Color("#822a20"))
	title.add_theme_constant_override("outline_size", 10)
	title.add_theme_color_override("font_shadow_color", Color("#3a1524"))
	title.add_theme_constant_override("shadow_offset_x", 5)
	title.add_theme_constant_override("shadow_offset_y", 8)
	title.modulate.a = 0.0
	_set_box(title, 0.04, 0.30, 0.96, 0.52)
	add_child(title)

	subtitle = _make_label("THE VOLCANIC LANDS", 29, Color("#ffe0a1"))
	subtitle.name = "GameSubtitle"
	subtitle.add_theme_color_override("font_outline_color", Color("#60221f"))
	subtitle.add_theme_constant_override("outline_size", 3)
	subtitle.modulate.a = 0.0
	_set_box(subtitle, 0.15, 0.54, 0.85, 0.65)
	add_child(subtitle)

	start_button = Button.new()
	start_button.name = "TapToStart"
	start_button.text = "TAP TO START"
	start_button.add_theme_font_size_override("font_size", 28)
	start_button.add_theme_color_override("font_color", Color("#fff2d4"))
	start_button.add_theme_stylebox_override("normal", _start_button_style(Color("#ae482b")))
	start_button.add_theme_stylebox_override("hover", _start_button_style(Color("#c35b32")))
	start_button.add_theme_stylebox_override("pressed", _start_button_style(Color("#873820")))
	start_button.anchor_left = 0.35
	start_button.anchor_right = 0.65
	start_button.anchor_top = 0.68
	start_button.anchor_bottom = 0.78
	start_button.focus_mode = Control.FOCUS_NONE
	start_button.modulate.a = 0.0
	start_button.pressed.connect(_transition_to_menu)
	add_child(start_button)

func _animate_splash() -> void:
	await get_tree().process_frame
	title.pivot_offset = title.size * 0.5
	glow_title.pivot_offset = glow_title.size * 0.5
	var fade_in := create_tween()
	fade_in.tween_property(self, "modulate:a", 1.0, 0.9).set_ease(Tween.EASE_OUT)
	var intro := create_tween().set_parallel(true)
	intro.tween_property(title, "modulate:a", 1.0, 0.65).set_ease(Tween.EASE_OUT)
	intro.tween_property(title, "scale", Vector2.ONE, 0.65).from(Vector2(0.82, 0.82)).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	intro.tween_property(glow_title, "modulate:a", 0.24, 0.7).set_ease(Tween.EASE_OUT)
	intro.tween_property(glow_title, "scale", Vector2(1.025, 1.12), 0.7).from(Vector2(0.84, 0.9)).set_ease(Tween.EASE_OUT)
	var subtitle_tween := create_tween()
	subtitle_tween.tween_interval(0.28)
	subtitle_tween.tween_property(subtitle, "modulate:a", 1.0, 0.48).set_ease(Tween.EASE_OUT)
	var button_tween := create_tween()
	button_tween.tween_interval(0.45)
	button_tween.tween_property(start_button, "modulate:a", 1.0, 0.4).set_ease(Tween.EASE_OUT)
	var pulse := create_tween().set_loops()
	pulse.tween_property(start_button, "scale", Vector2(1.04, 1.04), 0.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	pulse.tween_property(start_button, "scale", Vector2.ONE, 0.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _input(event: InputEvent) -> void:
	if transitioning:
		return
	if event is InputEventScreenTouch and event.pressed:
		_transition_to_menu()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_transition_to_menu()
	elif event is InputEventKey and event.pressed and not event.echo:
		_transition_to_menu()

func _transition_to_menu() -> void:
	if transitioning:
		return
	transitioning = true
	var outro := create_tween()
	outro.tween_property(self, "modulate:a", 0.0, 0.28).set_ease(Tween.EASE_IN)
	outro.tween_callback(func(): start_requested.emit())

func _set_box(control: Control, left: float, top: float, right: float, bottom: float) -> void:
	control.anchor_left = left
	control.anchor_top = top
	control.anchor_right = right
	control.anchor_bottom = bottom
	control.offset_left = 0.0
	control.offset_top = 0.0
	control.offset_right = 0.0
	control.offset_bottom = 0.0
	control.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	control.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _make_label(text_value: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text_value
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color("#371a26"))
	label.add_theme_constant_override("shadow_offset_x", 3)
	label.add_theme_constant_override("shadow_offset_y", 5)
	label.clip_text = false
	return label

func _start_button_style(fill: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = Color("#ffc44f")
	style.set_border_width_all(3)
	style.set_corner_radius_all(18)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	return style
