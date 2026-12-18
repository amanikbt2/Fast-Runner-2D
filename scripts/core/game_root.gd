extends Node2D

const PLAYER_SCRIPT := preload("res://scripts/player/player.gd")
const OBJECT_SCRIPT := preload("res://scripts/worlds/world_object.gd")
const MOVING_PLATFORM_SCRIPT := preload("res://scripts/worlds/moving_platform.gd")
const HOME_BACKGROUND := preload("res://assets/backgrounds/home_static.png")
const HOME_COIN_BUTTON_TEXTURE := preload("res://assets/backgrounds/home_coin_button.png")
const HOME_LOGO := preload("res://assets/backgrounds/home_logo.png")
const HOME_SMOKE_TEXTURE := preload("res://assets/Custom_Assets/Home_Assets/Volcanic Smoke and Embers Cloud.png")
const HOME_PALM_TEXTURE := preload("res://assets/home_world/home_palm.png")
const HOME_VINE_HORIZONTAL := preload("res://assets/home_world/home_vine_horizontal.png")
const HOME_VINE_HANGING := preload("res://assets/home_world/home_vine_hanging.png")
const HOME_FLOWER_CLUSTER := preload("res://assets/home_world/home_flower_cluster.png")
const HOME_FLOWER_BIRD := preload("res://assets/home_world/home_flower_bird.png")
const HOME_FLOWER_HIBISCUS := preload("res://assets/home_world/home_flower_hibiscus.png")
const HOME_WORLD_BACKGROUND := preload("res://assets/home_world/ruins_landscape.png")
const HOME_WORLD_CLOUD := preload("res://assets/home_world/volcanic_cloud.png")
const HOME_WORLD_CANOPY := preload("res://assets/home_world/canopy.png")
const LEVEL_ONE_VOLCANO_BACKGROUND := preload("res://assets/backgrounds/home_volcano.png")
const BLOCK_GRASS_TEXTURE := preload("res://assets/kenney/kenney_block-pack/PNG/Default (64px)/tileGrass.png")
const BLOCK_CRATE_TEXTURE := preload("res://assets/kenney/kenney_block-pack/PNG/Default (64px)/box.png")
const HOME_NINJA_SCRIPT := preload("res://scripts/menu/home_ninja.gd")
const HOME_BIRDS_SCRIPT := preload("res://scripts/menu/home_birds.gd")
const HOME_SUN_SCRIPT := preload("res://scripts/menu/home_sun.gd")
const WORLD_SELECT_BACKGROUND := preload("res://assets/backgrounds/world_select.png")
const WORLD_SELECT_PAGE_TWO_BACKGROUND := preload("res://assets/backgrounds/world_select_page_two.png")
const WORLD_UNLOCK_BANNER := preload("res://assets/backgrounds/world_unlock_banner.png")
const WORLD_SELECT_VOLCANO := preload("res://assets/home_world/volcanic_island_world_select.png")
const WORLD_SELECT_DESERT := preload("res://assets/home_world/desert_dash_island_world_select.png")
const WORLD_SELECT_ICE := preload("res://assets/home_world/ice_realm_island_world_select.png")
const WORLD_SELECT_JUNGLE := preload("res://assets/home_world/jungle_ruins_island_world_select.png")
const WORLD_SELECT_SPACE := preload("res://assets/home_world/space_run_island_world_select.png")
const WORLD_SELECT_CITY_PAGE_2 := preload("res://assets/home_world/city_world_select.png")
const WORLD_SELECT_CANDY_PAGE_2 := preload("res://assets/home_world/candy_world_select.png")
const WORLD_SELECT_SPACE_PAGE_2 := preload("res://assets/home_world/space_world_select.png")
const WORLD_SELECT_BEACH_PAGE_2 := preload("res://assets/home_world/beach_world_select.png")
const WORLD_SELECT_PORT_PAGE_2 := preload("res://assets/home_world/port_world_select.png")
const WORLD_SELECT_AMBIENCE_SCRIPT := preload("res://scripts/core/world_select_ambience.gd")
const PAUSE_MENU_ART := preload("res://assets/backgrounds/pause_menu.png")
var LEVELS: Array[Dictionary] = []

var state: String = "splash"
var current_level: int = 1
var selected_world_id: int = 1
var world_select_page: int = 1
var run_score: int = 0
var run_coins: int = 0
var crystals: int = 0
var level_time: float = 0.0
var level_length: float = 3900.0
var start_position := Vector2(100, 440)
var player: RunnerPlayer
var world: Node2D
var camera: Camera2D
var ui: CanvasLayer
var hud_label: Label
var hud_hearts_label: Label
var progress_bar: ProgressBar
var power_label: Label
var touch_jump: Button
var start_prompt: Button
var panel: Control
var splash_screen: CanvasLayer
var level_select_screen: CanvasLayer
var level_data: Dictionary
var settings_music: HSlider
var settings_sfx: HSlider
var toast: Label
var crumble_nodes: Array[Node2D] = []
var enable_tutorial_prompts: bool = true
var collision_debug_enabled: bool = false

func _ready() -> void:
	LEVELS = LevelManager.levels
	_build_ui()
	_show_splash()

func _process(delta: float) -> void:
	if state == "playing" and is_instance_valid(player):
		if not player.run_started and (Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("ui_left") or Input.is_action_just_pressed("ui_right")):
			_begin_run()
		if player.run_started:
			level_time += delta
			if player.position.y > 850.0:
				_on_player_died()
			if player.position.x >= level_length - 140.0 and not is_instance_valid(world.get_node_or_null("VolcanoBoss")):
				_complete_level()
		_update_hud()
	if state == "playing" and Input.is_action_just_pressed("pause"):
		_show_pause()
	if state == "playing" and Input.is_action_just_pressed("restart"):
		start_level(current_level)

func _unhandled_key_input(event: InputEvent) -> void:
	if state != "playing" or not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode == KEY_F3:
		collision_debug_enabled = not collision_debug_enabled
		if is_instance_valid(world):
			for node in get_tree().get_nodes_in_group("world_objects"):
				if node is WorldObject and node.get_parent() == world:
					node.set_collision_debug(collision_debug_enabled)
		_show_toast("HITBOX DEBUG " + ("ON" if collision_debug_enabled else "OFF"), 1.2)
		get_viewport().set_input_as_handled()

func _build_ui() -> void:
	ui = CanvasLayer.new()
	ui.name = "Interface"
	ui.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(ui)
	panel = Control.new()
	panel.name = "ScreenUI"
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.add_child(panel)
	_make_toast()

func _make_toast() -> void:
	toast = Label.new()
	toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	toast.position = Vector2(-200, 100)
	toast.size = Vector2(400, 48)
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast.add_theme_font_size_override("font_size", 28)
	toast.add_theme_color_override("font_color", Color("#fff4e7"))
	toast.visible = false
	ui.add_child(toast)

func _clear_ui() -> void:
	for child in panel.get_children(): child.queue_free()

func _screen_background() -> void:
	var bg := Control.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var color_rect := ColorRect.new()
	color_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color_rect.color = Color("#17121d")
	bg.add_child(color_rect)
	var art := _menu_art()
	bg.add_child(art)
	panel.add_child(bg)

func _menu_art() -> Control:
	var art := Control.new()
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var volcano := Polygon2D.new()
	volcano.polygon = PackedVector2Array([Vector2(0, 600), Vector2(250, 400), Vector2(370, 470), Vector2(630, 180), Vector2(870, 480), Vector2(1030, 380), Vector2(1280, 600), Vector2(1280, 720), Vector2(0, 720)])
	volcano.color = Color("#3b2931")
	art.add_child(volcano)
	var glow := Polygon2D.new()
	glow.polygon = PackedVector2Array([Vector2(540, 290), Vector2(630, 180), Vector2(690, 290), Vector2(650, 270), Vector2(615, 290)])
	glow.color = Color("#ff7623")
	art.add_child(glow)
	for i in range(14):
		var ember := Polygon2D.new()
		ember.polygon = PackedVector2Array([Vector2(-3,-3),Vector2(3,-3),Vector2(3,3),Vector2(-3,3)])
		ember.position = Vector2(fposmod(i * 197.0 + 70.0, 1280.0), 240.0 + fposmod(i * 83.0, 300.0))
		ember.color = Color("#ffad39", 0.65)
		art.add_child(ember)
	return art

func _show_splash() -> void:
	state = "splash"
	_clear_ui()
	var splash_scene := load("res://scenes/splash/splash_screen.tscn") as PackedScene
	if splash_scene == null:
		push_error("Unable to load splash screen; opening the main menu instead.")
		_show_main_menu()
		return
	var splash_instance := splash_scene.instantiate()
	if splash_instance == null or not splash_instance is CanvasLayer:
		push_error("Unable to create splash screen; opening the main menu instead.")
		_show_main_menu()
		return
	splash_screen = splash_instance as CanvasLayer
	splash_screen.name = "SplashScreen"
	var splash_layout := splash_screen.get_node_or_null("SplashLayout")
	if splash_layout == null or not splash_layout.has_signal("start_requested"):
		push_error("Splash screen is missing its start signal; opening the main menu instead.")
		splash_screen.queue_free()
		splash_screen = null
		_show_main_menu()
		return
	splash_layout.connect("start_requested", _on_splash_start_requested)
	add_child(splash_screen)

func _on_splash_start_requested() -> void:
	if state != "splash":
		return
	if is_instance_valid(splash_screen):
		splash_screen.queue_free()
	splash_screen = null
	_show_main_menu()

func _show_main_menu() -> void:
	_dispose_level_world()
	_dispose_level_select_screen()
	state = "menu"
	_clear_ui()
	_home_background()
	_add_home_sun()
	_add_home_clouds()
	_add_home_birds()
	_add_home_waterfall_effects()
	_add_home_lava_flow()
	_add_home_volcano_smoke()
	_add_home_ninja()
	_add_home_palm_tree()
	_add_corner_vines()
	_add_home_logo()
	_add_home_play_button()
	_add_home_menu_button("WorldsButton", "★", "WORLDS", Vector2(112, 594), Vector2(178, 105), Color("#b25cff"), Color("#5414d2"), Color("#f3c2ff"), _show_world_select, 30, 20, 48.0)
	_add_home_menu_button("SettingsButton", "⚙", "SETTINGS", Vector2(292, 594), Vector2(187, 105), Color("#52d9ff"), Color("#0068d9"), Color("#a6f2ff"), _show_settings, 30, 19, 48.0)
	_add_home_menu_button("AboutButton", "i", "ABOUT", Vector2(825, 594), Vector2(185, 105), Color("#a5ff39"), Color("#00a523"), Color("#e0ff9b"), _show_about, 30, 21, 48.0)
	_add_home_menu_button("ExitButton", "↪", "EXIT", Vector2(1008, 594), Vector2(170, 105), Color("#ff6266"), Color("#c9001b"), Color("#ffc1bd"), func(): get_tree().quit(), 30, 21, 48.0)
	_add_home_menu_button("MusicButton", "♫", "", Vector2(1088, 14), Vector2(78, 78), Color("#53689e"), Color("#111b3d"), Color("#bdc8ef"), _toggle_music, 39, 0, 38.0)
	_add_home_menu_button("SoundButton", "◖))", "", Vector2(1183, 14), Vector2(78, 78), Color("#53689e"), Color("#111b3d"), Color("#bdc8ef"), _toggle_sfx, 24, 0, 38.0)
	_add_home_coin_button()

func _add_coin_count_overlay() -> void:
	var count_panel := Panel.new()
	count_panel.position = Vector2(96, 25)
	count_panel.size = Vector2(90, 43)
	var count_style := StyleBoxFlat.new()
	count_style.bg_color = Color("#111725", 0.98)
	count_style.set_corner_radius_all(7)
	count_panel.add_theme_stylebox_override("panel", count_style)
	panel.add_child(count_panel)
	var count_label := _label(str(SaveManager.total_coins), 30, Color.WHITE)
	count_label.position = Vector2(0, -2)
	count_label.size = Vector2(90, 45)
	count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	count_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	count_panel.add_child(count_label)

func _home_background(background_name: String = "HomeScreenArtwork") -> void:
	var background := TextureRect.new()
	background.name = background_name
	background.texture = HOME_BACKGROUND
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_SCALE
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(background)

func _add_home_play_button() -> void:
	var glow := Panel.new()
	glow.name = "PlayButtonGlow"
	glow.position = Vector2(490, 581)
	glow.size = Vector2(320, 120)
	glow.pivot_offset = glow.size * 0.5
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var glow_style := StyleBoxFlat.new()
	glow_style.bg_color = Color(1.0, 0.5, 0.08, 0.0)
	glow_style.border_color = Color.TRANSPARENT
	glow_style.set_border_width_all(0)
	glow_style.set_corner_radius_all(52)
	glow_style.shadow_color = Color(1.0, 0.38, 0.04, 0.5)
	glow_style.shadow_size = 17
	glow_style.shadow_offset = Vector2.ZERO
	glow.add_theme_stylebox_override("panel", glow_style)
	panel.add_child(glow)
	var glow_tween := glow.create_tween().set_loops()
	glow_tween.tween_property(glow, "modulate:a", 0.35, 1.15).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	glow_tween.tween_property(glow, "modulate:a", 0.8, 1.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	var button := TextureButton.new()
	button.name = "HomePlayButton"
	button.position = Vector2(490, 581)
	button.size = Vector2(320, 120)
	button.pivot_offset = button.size * 0.5
	button.texture_normal = _make_play_button_texture()
	button.texture_hover = button.texture_normal
	button.texture_pressed = button.texture_normal
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_SCALE
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(_show_world_select)
	button.pressed.connect(func(): get_node("/root/AudioManager").play_tone(550.0, 0.055))
	button.mouse_entered.connect(func(): button.modulate = Color(1.08, 1.07, 1.02, 1.0))
	button.mouse_exited.connect(func(): button.modulate = Color.WHITE)
	button.button_down.connect(func():
		button.modulate = Color(0.90, 0.84, 0.72, 1.0)
		_animate_home_button_press(button)
	)
	button.button_up.connect(func():
		button.modulate = Color.WHITE
		_animate_home_button_release(button)
	)
	panel.add_child(button)
	var play_pulse := button.create_tween().set_loops()
	play_pulse.tween_property(button, "scale", Vector2.ONE * 1.025, 1.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	play_pulse.tween_property(button, "scale", Vector2.ONE, 1.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	button.set_meta("home_scale_tween", play_pulse)
	var label := Label.new()
	label.name = "PlayButtonLabel"
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.text = "▶  PLAY"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 43)
	label.add_theme_color_override("font_color", Color("#fff8e9"))
	label.add_theme_color_override("font_outline_color", Color("#76220d"))
	label.add_theme_constant_override("outline_size", 6)
	label.add_theme_color_override("font_shadow_color", Color(0.27, 0.06, 0.0, 0.75))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 3)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(label)

func _add_home_coin_button() -> void:
	var button := TextureButton.new()
	button.name = "HomeCoinButton"
	button.position = Vector2.ZERO
	button.size = Vector2(336, 130)
	button.texture_normal = HOME_COIN_BUTTON_TEXTURE
	button.texture_hover = HOME_COIN_BUTTON_TEXTURE
	button.texture_pressed = HOME_COIN_BUTTON_TEXTURE
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_SCALE
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(func(): _show_toast("COIN SHOP COMING SOON", 1.4))
	button.pressed.connect(func(): get_node("/root/AudioManager").play_tone(550.0, 0.055))
	panel.add_child(button)

func _add_home_menu_button(button_name: String, icon_text: String, caption: String, button_position: Vector2, button_size: Vector2, color_top: Color, color_bottom: Color, border_color: Color, action: Callable, icon_font_size: int, caption_font_size: int, corner_radius: float) -> void:
	var button := TextureButton.new()
	button.name = button_name
	button.position = button_position
	button.size = button_size
	button.pivot_offset = button.size * 0.5
	button.texture_normal = _make_gradient_button_texture(Vector2i(roundi(button_size.x), roundi(button_size.y)), color_top, color_bottom, border_color, corner_radius)
	button.texture_hover = button.texture_normal
	button.texture_pressed = button.texture_normal
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_SCALE
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	button.pressed.connect(func(): get_node("/root/AudioManager").play_tone(550.0, 0.055))
	button.mouse_entered.connect(func(): button.modulate = Color(1.08, 1.07, 1.02, 1.0))
	button.mouse_exited.connect(func(): button.modulate = Color.WHITE)
	button.button_down.connect(func():
		button.modulate = Color(0.88, 0.84, 0.78, 1.0)
		_animate_home_button_press(button)
	)
	button.button_up.connect(func():
		button.modulate = Color.WHITE
		_animate_home_button_release(button)
	)
	panel.add_child(button)
	var icon := Label.new()
	icon.name = "ButtonIcon"
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.add_theme_font_size_override("font_size", icon_font_size)
	icon.add_theme_color_override("font_color", Color.WHITE)
	icon.add_theme_color_override("font_outline_color", Color(0.10, 0.12, 0.20, 0.85))
	icon.add_theme_constant_override("outline_size", 3)
	icon.add_theme_color_override("font_shadow_color", Color(0.05, 0.05, 0.12, 0.55))
	icon.add_theme_constant_override("shadow_offset_y", 2)
	icon.text = icon_text
	icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	icon.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if caption.is_empty():
		icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	else:
		icon.position = Vector2(0, button_size.y * 0.04)
		icon.size = Vector2(button_size.x, button_size.y * 0.52)
	button.add_child(icon)
	if not caption.is_empty():
		var caption_label := Label.new()
		caption_label.name = "ButtonCaption"
		caption_label.position = Vector2(0, button_size.y * 0.54)
		caption_label.size = Vector2(button_size.x, button_size.y * 0.36)
		caption_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		caption_label.text = caption
		caption_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		caption_label.add_theme_font_size_override("font_size", caption_font_size)
		caption_label.add_theme_color_override("font_color", Color.WHITE)
		caption_label.add_theme_color_override("font_outline_color", Color(0.08, 0.09, 0.16, 0.9))
		caption_label.add_theme_constant_override("outline_size", 4)
		caption_label.add_theme_color_override("font_shadow_color", Color(0.05, 0.05, 0.12, 0.6))
		caption_label.add_theme_constant_override("shadow_offset_y", 2)
		button.add_child(caption_label)

func _animate_home_button_press(button: Control) -> void:
	var tween := _new_home_button_scale_tween(button)
	tween.tween_property(button, "scale", Vector2.ONE * 0.94, 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _animate_home_button_release(button: Control) -> void:
	var tween := _new_home_button_scale_tween(button)
	tween.tween_property(button, "scale", Vector2.ONE * 1.055, 0.11).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(button, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _new_home_button_scale_tween(button: Control) -> Tween:
	if button.has_meta("home_scale_tween"):
		var previous: Variant = button.get_meta("home_scale_tween")
		if previous is Tween and previous.is_running():
			previous.kill()
	var tween := button.create_tween()
	button.set_meta("home_scale_tween", tween)
	return tween

func _make_gradient_button_texture(size: Vector2i, color_top: Color, color_bottom: Color, border_color: Color, corner_radius: float) -> Texture2D:
	var image := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	var center := Vector2(size) * 0.5
	var outer_half := center - Vector2(2.0, 2.0)
	var inner_half := center - Vector2(7.0, 7.0)
	var outer_radius := minf(corner_radius, minf(outer_half.x, outer_half.y))
	var inner_radius := maxf(outer_radius - 5.0, 1.0)
	for y in range(size.y):
		for x in range(size.x):
			var point := Vector2(x, y) - center
			var color := Color.TRANSPARENT
			if _rounded_box_distance(point - Vector2(0.0, 4.0), outer_half + Vector2(1.0, 1.0), outer_radius) <= 0.0:
				color = Color(0.12, 0.04, 0.08, 0.52)
			if _rounded_box_distance(point, outer_half, outer_radius) <= 0.0:
				color = border_color
			if _rounded_box_distance(point, inner_half, inner_radius) <= 0.0:
				var gradient_position := clampf((point.y + center.y) / size.y, 0.0, 1.0)
				color = color_top.lerp(color_bottom, gradient_position)
				if point.y < -center.y * 0.35:
					color = color.lightened(0.10)
			image.set_pixel(x, y, color)
	return ImageTexture.create_from_image(image)

func _make_play_button_texture() -> Texture2D:
	var image := Image.create(320, 120, false, Image.FORMAT_RGBA8)
	var center := Vector2(160, 54)
	for y in range(120):
		for x in range(320):
			var point := Vector2(x, y) - center
			var color := Color.TRANSPARENT
			if _rounded_box_distance(point - Vector2(0, 5), Vector2(157, 50), 45.0) <= 0.0:
				color = Color(0.22, 0.065, 0.015, 0.62)
			if _rounded_box_distance(point, Vector2(156, 49), 44.0) <= 0.0:
				color = Color("#a54108")
			if _rounded_box_distance(point, Vector2(149, 42), 38.0) <= 0.0:
				var gradient_position := clampf((point.y + 42.0) / 84.0, 0.0, 1.0)
				color = Color("#ffd94a").lerp(Color("#ff7900"), gradient_position)
				if point.y < -30.0:
					color = color.lightened(0.12)
			image.set_pixel(x, y, color)
	return ImageTexture.create_from_image(image)

func _rounded_box_distance(point: Vector2, half_size: Vector2, radius: float) -> float:
	var q := Vector2(absf(point.x), absf(point.y)) - (half_size - Vector2.ONE * radius)
	var outside := Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length()
	return outside + minf(maxf(q.x, q.y), 0.0) - radius

func _add_home_birds() -> void:
	var birds := Node2D.new()
	birds.name = "HomeSkyBirds"
	birds.set_script(HOME_BIRDS_SCRIPT)
	panel.add_child(birds)

func _add_home_sun() -> void:
	var sun := Node2D.new()
	sun.name = "HomeAnimatedSun"
	sun.position = Vector2(900, 145)
	sun.set_script(HOME_SUN_SCRIPT)
	panel.add_child(sun)

func _add_home_clouds() -> void:
	var clouds := Control.new()
	clouds.name = "HomeSkyClouds"
	clouds.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	clouds.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clouds.set_script(load("res://scripts/menu/home_clouds.gd"))
	panel.add_child(clouds)

func _add_home_waterfall_effects() -> void:
	var droplet := _make_water_droplet_texture()
	_add_waterfall_stream("LeftWaterfallFlow", Vector2(330, 439), 26.0, droplet)
	_add_waterfall_splash("LeftWaterfallSplash", Vector2(330, 505), 36.0, droplet)
	_add_waterfall_mist("LeftWaterfallMist", Vector2(330, 510), 46.0)
	_add_waterfall_stream("CenterWaterfallFlow", Vector2(485, 442), 17.0, droplet)
	_add_waterfall_splash("CenterWaterfallSplash", Vector2(485, 505), 27.0, droplet)
	_add_waterfall_mist("CenterWaterfallMist", Vector2(485, 510), 33.0)
	_add_waterfall_stream("DistantWaterfallFlow", Vector2(655, 445), 18.0, droplet)
	_add_waterfall_splash("DistantWaterfallSplash", Vector2(655, 505), 28.0, droplet)
	_add_waterfall_mist("DistantWaterfallMist", Vector2(655, 510), 34.0)
	_add_waterfall_stream("RightWaterfallFlow", Vector2(865, 434), 24.0, droplet)
	_add_waterfall_splash("RightWaterfallSplash", Vector2(865, 505), 34.0, droplet)
	_add_waterfall_mist("RightWaterfallMist", Vector2(865, 510), 44.0)

func _add_home_lava_flow() -> void:
	var lava_texture := _make_lava_particle_texture()
	_add_lava_stream("VolcanoLavaLeft", Vector2(1001, 195), Vector3(-0.42, 0.91, 0.0), lava_texture)
	_add_lava_stream("VolcanoLavaCenter", Vector2(1016, 193), Vector3(-0.08, 1.0, 0.0), lava_texture)
	_add_lava_stream("VolcanoLavaRight", Vector2(1031, 198), Vector3(0.42, 0.91, 0.0), lava_texture)

func _add_lava_stream(effect_name: String, origin: Vector2, flow_direction: Vector3, particle_texture: Texture2D) -> void:
	var flow := GPUParticles2D.new()
	flow.name = effect_name
	flow.position = origin
	flow.amount = 28
	flow.lifetime = 1.65
	flow.preprocess = 1.0
	flow.texture = particle_texture
	flow.z_index = 0
	flow.emitting = true
	var material := ParticleProcessMaterial.new()
	material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	material.emission_box_extents = Vector3(4.0, 3.0, 0.0)
	material.direction = flow_direction.normalized()
	material.spread = 9.0
	material.initial_velocity_min = 24.0
	material.initial_velocity_max = 43.0
	material.gravity = Vector3(0.0, 12.0, 0.0)
	material.damping_min = 1.0
	material.damping_max = 3.0
	material.scale_min = 0.16
	material.scale_max = 0.34
	material.color = Color(1.0, 0.42, 0.06, 0.9)
	var glow := Gradient.new()
	glow.set_color(0, Color(1.0, 0.9, 0.28, 0.0))
	glow.set_color(1, Color(0.95, 0.08, 0.015, 0.0))
	glow.add_point(0.12, Color(1.0, 0.82, 0.12, 0.95))
	glow.add_point(0.48, Color(1.0, 0.34, 0.025, 0.85))
	glow.add_point(0.78, Color(0.9, 0.08, 0.015, 0.38))
	var glow_ramp := GradientTexture1D.new()
	glow_ramp.gradient = glow
	material.color_ramp = glow_ramp
	flow.process_material = material
	panel.add_child(flow)

func _make_lava_particle_texture() -> Texture2D:
	var image := Image.create(16, 28, false, Image.FORMAT_RGBA8)
	for y in range(28):
		for x in range(16):
			var dx: float = (float(x) - 7.5) / 7.5
			var dy: float = (float(y) - 13.5) / 13.5
			var edge: float = clampf(1.0 - sqrt(dx * dx + dy * dy), 0.0, 1.0)
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, pow(edge, 1.5)))
	return ImageTexture.create_from_image(image)

func _add_waterfall_mist(effect_name: String, origin: Vector2, mist_width: float) -> void:
	var mist := GPUParticles2D.new()
	mist.name = effect_name
	mist.position = origin
	mist.amount = 150
	mist.lifetime = 2.6
	mist.preprocess = 1.8
	mist.texture = _make_water_mist_texture()
	mist.z_index = 0
	mist.emitting = true
	var material := ParticleProcessMaterial.new()
	material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	material.emission_box_extents = Vector3(mist_width + 8.0, 5.0, 0.0)
	material.direction = Vector3(0.0, -1.0, 0.0)
	material.spread = 46.0
	material.initial_velocity_min = 8.0
	material.initial_velocity_max = 24.0
	material.gravity = Vector3(0.0, 3.0, 0.0)
	material.damping_min = 2.0
	material.damping_max = 5.0
	material.scale_min = 0.58
	material.scale_max = 1.12
	material.color = Color(0.9, 0.97, 1.0, 0.42)
	material.color_ramp = _water_fade_ramp(0.46, 0.28)
	mist.process_material = material
	panel.add_child(mist)

func _make_water_mist_texture() -> Texture2D:
	var image := Image.create(96, 56, false, Image.FORMAT_RGBA8)
	var puffs: Array[Vector4] = [
		Vector4(0.18, 0.58, 0.17, 0.31), Vector4(0.34, 0.43, 0.19, 0.37),
		Vector4(0.53, 0.53, 0.20, 0.36), Vector4(0.70, 0.42, 0.18, 0.33),
		Vector4(0.84, 0.60, 0.14, 0.27), Vector4(0.48, 0.72, 0.25, 0.24)
	]
	for y in range(56):
		for x in range(96):
			var density := 0.0
			for puff_index in range(puffs.size()):
				var puff: Vector4 = puffs[puff_index]
				var dx: float = (float(x) / 95.0 - puff.x) / puff.z
				var dy: float = (float(y) / 55.0 - puff.y) / puff.w
				density += exp(-(dx * dx + dy * dy) * 2.6)
			var alpha := (1.0 - exp(-density * 0.85)) * smoothstep(0.0, 0.1, float(y) / 55.0)
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, alpha))
	return ImageTexture.create_from_image(image)

func _make_water_droplet_texture() -> Texture2D:
	var image := Image.create(14, 28, false, Image.FORMAT_RGBA8)
	for y in range(28):
		for x in range(14):
			var dx := (float(x) - 6.5) / 6.5
			var dy := (float(y) - 13.5) / 13.5
			var edge := clampf(1.0 - Vector2(dx, dy).length(), 0.0, 1.0)
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, pow(edge, 1.4)))
	return ImageTexture.create_from_image(image)

func _water_fade_ramp(start_alpha: float, middle_alpha: float) -> GradientTexture1D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1.0, 1.0, 1.0, start_alpha))
	gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	gradient.add_point(0.72, Color(1.0, 1.0, 1.0, middle_alpha))
	var ramp := GradientTexture1D.new()
	ramp.gradient = gradient
	return ramp

func _add_waterfall_stream(effect_name: String, origin: Vector2, stream_width: float, droplet: Texture2D) -> void:
	var stream := GPUParticles2D.new()
	stream.name = effect_name
	stream.position = origin
	stream.amount = 280
	stream.lifetime = 0.6
	stream.preprocess = 0.8
	stream.texture = droplet
	stream.z_index = 0
	stream.emitting = true
	var material := ParticleProcessMaterial.new()
	material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	material.emission_box_extents = Vector3(stream_width, 3.0, 0.0)
	material.direction = Vector3(0.0, 1.0, 0.0)
	material.spread = 5.0
	material.initial_velocity_min = 78.0
	material.initial_velocity_max = 102.0
	material.gravity = Vector3(0.0, 22.0, 0.0)
	material.scale_min = 0.22
	material.scale_max = 0.48
	material.color = Color(0.55, 0.88, 1.0, 0.9)
	material.color_ramp = _water_fade_ramp(0.76, 0.62)
	stream.process_material = material
	panel.add_child(stream)

func _add_waterfall_splash(effect_name: String, origin: Vector2, splash_width: float, droplet: Texture2D) -> void:
	var splash := GPUParticles2D.new()
	splash.name = effect_name
	splash.position = origin
	splash.amount = 210
	splash.lifetime = 0.9
	splash.preprocess = 0.6
	splash.texture = droplet
	splash.z_index = 0
	splash.emitting = true
	var material := ParticleProcessMaterial.new()
	material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	material.emission_box_extents = Vector3(splash_width, 3.0, 0.0)
	material.direction = Vector3(0.0, -1.0, 0.0)
	material.spread = 68.0
	material.initial_velocity_min = 35.0
	material.initial_velocity_max = 112.0
	material.gravity = Vector3(0.0, 190.0, 0.0)
	material.scale_min = 0.16
	material.scale_max = 0.34
	material.color = Color(0.58, 0.9, 1.0, 0.9)
	material.color_ramp = _water_fade_ramp(0.9, 0.62)
	splash.process_material = material
	panel.add_child(splash)

func _add_home_volcano_smoke() -> void:
	var smoke := GPUParticles2D.new()
	smoke.name = "HomeVolcanoSmoke"
	smoke.position = Vector2(1050, 185)
	smoke.amount = 110
	smoke.lifetime = 3.8
	smoke.preprocess = 2.5
	smoke.texture = HOME_SMOKE_TEXTURE
	smoke.z_index = 0
	var material := ParticleProcessMaterial.new()
	material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	material.emission_box_extents = Vector3(34.0, 7.0, 0.0)
	material.direction = Vector3(-0.12, -1.0, 0.0)
	material.spread = 24.0
	material.initial_velocity_min = 20.0
	material.initial_velocity_max = 46.0
	material.gravity = Vector3(-5.0, -10.0, 0.0)
	material.damping_min = 3.0
	material.damping_max = 8.0
	material.scale_min = 0.035
	material.scale_max = 0.085
	material.color = Color(0.72, 0.74, 0.78, 0.62)
	var fade := Gradient.new()
	fade.set_color(0, Color(0.72, 0.74, 0.78, 0.0))
	fade.set_color(1, Color(0.62, 0.66, 0.73, 0.0))
	fade.add_point(0.12, Color(0.72, 0.74, 0.78, 0.55))
	fade.add_point(0.72, Color(0.62, 0.66, 0.73, 0.34))
	var fade_texture := GradientTexture1D.new()
	fade_texture.gradient = fade
	material.color_ramp = fade_texture
	smoke.process_material = material
	panel.add_child(smoke)

func _add_home_palm_tree() -> void:
	var trunk_sway := Node2D.new()
	trunk_sway.name = "HomePalmWindSway"
	trunk_sway.position = Vector2(90, 590)
	trunk_sway.z_index = 0
	var palm := Sprite2D.new()
	palm.name = "HomePalmTree"
	palm.texture = HOME_PALM_TEXTURE
	palm.centered = false
	palm.position = Vector2(-90, -518)
	palm.scale = Vector2(0.45, 0.45)
	trunk_sway.add_child(palm)
	panel.add_child(trunk_sway)
	_add_palm_flower(trunk_sway, HOME_FLOWER_CLUSTER, "PalmFlowerCluster", Vector2(-32, -28), 0.10, 1.4)
	_add_palm_flower(trunk_sway, HOME_FLOWER_BIRD, "PalmBirdFlower", Vector2(16, -48), 0.10, 1.2)
	_add_palm_flower(trunk_sway, HOME_FLOWER_HIBISCUS, "PalmHibiscus", Vector2(62, -25), 0.105, 1.5)
	_add_home_bees(trunk_sway)
	var wind := trunk_sway.create_tween().set_loops()
	wind.tween_property(trunk_sway, "rotation", deg_to_rad(0.65), 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	wind.tween_property(trunk_sway, "rotation", deg_to_rad(-0.65), 3.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _add_home_bees(parent: Node2D) -> void:
	var bee_script := load("res://scripts/menu/home_bee.gd")
	for index in range(2):
		var bee := Node2D.new()
		bee.name = "FlowerBee%d" % (index + 1)
		bee.set_script(bee_script)
		bee.set("start_delay", float(index) * 1.6)
		parent.add_child(bee)

func _add_corner_vines() -> void:
	var corner_branch := Node2D.new()
	corner_branch.name = "CornerVineBranchSway"
	corner_branch.position = Vector2(-28, 78)
	corner_branch.z_index = 1
	var branch := Sprite2D.new()
	branch.name = "CornerCurvedVine"
	branch.texture = HOME_VINE_HORIZONTAL
	branch.centered = false
	branch.position = Vector2(-12, -12)
	branch.rotation = deg_to_rad(-42.0)
	branch.flip_h = true
	branch.scale = Vector2(0.16, 0.16)
	corner_branch.add_child(branch)
	panel.add_child(corner_branch)
	var branch_wind := corner_branch.create_tween().set_loops()
	branch_wind.tween_property(corner_branch, "rotation", deg_to_rad(1.4), 2.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	branch_wind.tween_property(corner_branch, "rotation", deg_to_rad(-1.4), 2.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	var corner_hang := Node2D.new()
	corner_hang.name = "CornerHangingVineSway"
	corner_hang.position = Vector2(-14, 78)
	corner_hang.z_index = 1
	var hanging_vine := Sprite2D.new()
	hanging_vine.name = "CornerHangingVine"
	hanging_vine.texture = HOME_VINE_HANGING
	hanging_vine.centered = false
	hanging_vine.position = Vector2(-38, -4)
	hanging_vine.scale = Vector2(0.11, 0.11)
	corner_hang.add_child(hanging_vine)
	panel.add_child(corner_hang)
	var hanging_wind := corner_hang.create_tween().set_loops()
	hanging_wind.tween_property(corner_hang, "rotation", deg_to_rad(1.8), 1.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	hanging_wind.tween_property(corner_hang, "rotation", deg_to_rad(-1.8), 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _add_palm_flower(parent: Node2D, texture: Texture2D, flower_name: String, offset: Vector2, flower_scale: float, sway_degrees: float) -> void:
	var flower_sway := Node2D.new()
	flower_sway.name = flower_name + "Sway"
	flower_sway.position = offset
	var flower := Sprite2D.new()
	flower.name = flower_name
	flower.texture = texture
	flower.scale = Vector2(flower_scale, flower_scale)
	flower_sway.add_child(flower)
	parent.add_child(flower_sway)
	var wind := flower_sway.create_tween().set_loops()
	wind.tween_property(flower_sway, "rotation", deg_to_rad(sway_degrees), 2.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	wind.tween_property(flower_sway, "rotation", deg_to_rad(-sway_degrees), 2.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _add_home_logo() -> void:
	var logo := Sprite2D.new()
	logo.name = "AnimatedHomeLogo"
	logo.texture = HOME_LOGO
	logo.position = Vector2(640, 142)
	logo.scale = Vector2(0.32, 0.32)
	logo.z_index = 1
	panel.add_child(logo)
	var shake := logo.create_tween().set_loops()
	shake.tween_property(logo, "rotation", 0.012, 0.055).set_trans(Tween.TRANS_LINEAR)
	shake.tween_property(logo, "rotation", -0.012, 0.055).set_trans(Tween.TRANS_LINEAR)
	shake.tween_property(logo, "rotation", 0.008, 0.045).set_trans(Tween.TRANS_LINEAR)
	shake.tween_property(logo, "rotation", 0.0, 0.055).set_trans(Tween.TRANS_LINEAR)
	shake.tween_interval(0.8)

func _add_home_ambience() -> void:
	var world := Control.new()
	world.name = "HomeAmbience"
	world.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	world.mouse_filter = Control.MOUSE_FILTER_IGNORE
	world.set_script(load("res://scripts/menu/home_world.gd"))
	panel.add_child(world)

func _add_home_ninja() -> void:
	var ninja := Node2D.new()
	ninja.name = "AnimatedHomeNinja"
	ninja.set_script(HOME_NINJA_SCRIPT)
	ninja.position = Vector2(640, 555)
	ninja.scale = Vector2(2.35, 2.35)
	ninja.z_index = 3
	panel.add_child(ninja)

func _add_play_button_glow() -> void:
	var glow := Panel.new()
	glow.name = "PlayButtonPop"
	glow.position = Vector2(495, 588)
	glow.size = Vector2(307, 108)
	glow.pivot_offset = glow.size * 0.5
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.z_index = 1
	var style := StyleBoxFlat.new()
	style.bg_color = Color(1.0, 0.78, 0.25, 0.025)
	style.border_color = Color("#ffe19a", 0.55)
	style.set_border_width_all(3)
	style.set_corner_radius_all(52)
	style.shadow_color = Color("#ffb326", 0.38)
	style.shadow_size = 10
	style.shadow_offset = Vector2.ZERO
	glow.add_theme_stylebox_override("panel", style)
	panel.add_child(glow)
	var pop := glow.create_tween().set_loops()
	pop.tween_interval(0.65)
	pop.tween_property(glow, "scale", Vector2(1.035, 1.045), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pop.parallel().tween_property(glow, "modulate:a", 0.95, 0.3)
	pop.tween_property(glow, "scale", Vector2.ONE, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	pop.parallel().tween_property(glow, "modulate:a", 0.48, 0.55)
	pop.tween_interval(1.0)

func _home_hotspot(pos: Vector2, dimensions: Vector2, callback: Callable) -> Button:
	var button := Button.new()
	button.position = pos
	button.size = dimensions
	button.text = ""
	button.focus_mode = Control.FOCUS_NONE
	for style_name in ["normal", "hover", "pressed", "focus"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color(1.0, 1.0, 1.0, 0.0)
		style.border_color = Color(1.0, 1.0, 1.0, 0.0)
		style.set_border_width_all(0)
		button.add_theme_stylebox_override(style_name, style)
	button.pressed.connect(callback)
	button.pressed.connect(func(): get_node("/root/AudioManager").play_tone(550.0, 0.055))
	panel.add_child(button)
	return button

func _toggle_music() -> void:
	var return_to_world_select := state == "world_select"
	SaveManager.music_volume = 0.0 if SaveManager.music_volume > 0.0 else 0.7
	get_node("/root/AudioManager").set_music_volume(SaveManager.music_volume)
	SaveManager.save_progress()
	_show_world_select(world_select_page) if return_to_world_select else _show_main_menu()

func _toggle_sfx() -> void:
	var return_to_world_select := state == "world_select"
	SaveManager.sfx_volume = 0.0 if SaveManager.sfx_volume > 0.0 else 0.8
	SaveManager.save_progress()
	_show_world_select(world_select_page) if return_to_world_select else _show_main_menu()

func _show_world_select(page: int = 1) -> void:
	_dispose_level_world()
	_dispose_level_select_screen()
	state = "world_select"
	world_select_page = clampi(page, 1, 2)
	_clear_ui()
	if world_select_page == 2:
		_build_world_select_page_two()
		return
	var background := TextureRect.new()
	background.name = "WorldSelectArtwork"
	background.texture = WORLD_SELECT_BACKGROUND
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_SCALE
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(background)
	var volcano_overlay := Sprite2D.new()
	volcano_overlay.name = "VolcanicLandsIslandArt"
	volcano_overlay.texture = WORLD_SELECT_VOLCANO
	volcano_overlay.position = Vector2(205, 318)
	volcano_overlay.scale = Vector2(0.53, 0.83)
	panel.add_child(volcano_overlay)
	var desert_overlay := Sprite2D.new()
	desert_overlay.name = "DesertDashIslandArt"
	desert_overlay.texture = WORLD_SELECT_DESERT
	desert_overlay.position = Vector2(466, 366)
	desert_overlay.scale = Vector2(0.45, 0.52)
	panel.add_child(desert_overlay)
	var ice_overlay := Sprite2D.new()
	ice_overlay.name = "IceRealmIslandArt"
	ice_overlay.texture = WORLD_SELECT_ICE
	ice_overlay.position = Vector2(720, 360)
	ice_overlay.scale = Vector2(0.28, 0.31)
	panel.add_child(ice_overlay)
	var jungle_overlay := Sprite2D.new()
	jungle_overlay.name = "JungleRuinsIslandArt"
	jungle_overlay.texture = WORLD_SELECT_JUNGLE
	jungle_overlay.position = Vector2(970, 360)
	jungle_overlay.scale = Vector2(0.24, 0.31)
	panel.add_child(jungle_overlay)
	var space_overlay := Sprite2D.new()
	space_overlay.name = "SpaceRunIslandArt"
	space_overlay.texture = WORLD_SELECT_SPACE
	space_overlay.position = Vector2(1170, 360)
	space_overlay.scale = Vector2(0.22, 0.31)
	panel.add_child(space_overlay)
	var ambience := Control.new()
	ambience.name = "WorldSelectAmbience"
	ambience.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ambience.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ambience.z_index = 1
	ambience.set_script(WORLD_SELECT_AMBIENCE_SCRIPT)
	panel.add_child(ambience)
	var world_star_centers := [Vector2.ZERO, Vector2(172, 302), Vector2(474, 311), Vector2(740, 309), Vector2(1002, 310), Vector2(1202, 310)]
	for world_id in range(1, 6):
		_add_world_star_count(world_id, world_star_centers[world_id])
	var world_badge_centers := [Vector2.ZERO, Vector2.ZERO, Vector2(482, 400), Vector2(746, 400), Vector2(1010, 384), Vector2(1210, 382)]
	for world_id in range(2, 6):
		if SaveManager.unlocked_level >= LevelManager.get_world_start_level(world_id):
			_add_world_open_badge(world_id, world_badge_centers[world_id])
	_home_hotspot(Vector2(24, 617), Vector2(196, 82), _show_main_menu)
	# Invisible hit areas line up with the controls printed into the map artwork.
	_home_hotspot(Vector2(204, 14), Vector2(60, 70), func(): _show_toast("COIN SHOP COMING SOON", 1.4))
	_home_hotspot(Vector2(1088, 14), Vector2(78, 78), _toggle_music)
	_home_hotspot(Vector2(1183, 14), Vector2(78, 78), _toggle_sfx)
	_home_hotspot(Vector2(44, 216), Vector2(290, 210), func(): _request_world(1))
	_home_hotspot(Vector2(340, 235), Vector2(250, 310), func(): _request_world(2))
	_home_hotspot(Vector2(590, 205), Vector2(250, 340), func(): _request_world(3))
	_home_hotspot(Vector2(845, 230), Vector2(280, 310), func(): _request_world(4))
	_home_hotspot(Vector2(1130, 245), Vector2(135, 300), func(): _request_world(5))
	_add_world_page_navigation()

func _build_world_select_page_two() -> void:
	var page_background := TextureRect.new()
	page_background.name = "WorldSelectPageTwoBackground"
	page_background.texture = WORLD_SELECT_PAGE_TWO_BACKGROUND
	page_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page_background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	page_background.stretch_mode = TextureRect.STRETCH_SCALE
	page_background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(page_background)

	var worlds: Array[Dictionary] = [
		{"name": "CITY WORLD", "texture": WORLD_SELECT_CITY_PAGE_2, "center": Vector2(132, 287), "scale": Vector2(0.12, 0.13)},
		{"name": "CANDY WORLD", "texture": WORLD_SELECT_CANDY_PAGE_2, "center": Vector2(384, 287), "scale": Vector2(0.11, 0.13)},
		{"name": "SPACE WORLD", "texture": WORLD_SELECT_SPACE_PAGE_2, "center": Vector2(636, 287), "scale": Vector2(0.20, 0.13)},
		{"name": "BEACH WORLD", "texture": WORLD_SELECT_BEACH_PAGE_2, "center": Vector2(888, 287), "scale": Vector2(0.105, 0.13)},
		{"name": "PORT WORLD", "texture": WORLD_SELECT_PORT_PAGE_2, "center": Vector2(1140, 287), "scale": Vector2(0.115, 0.13)}
	]
	for index in range(worlds.size()):
		var world_info: Dictionary = worlds[index]
		var island := Sprite2D.new()
		island.name = "PageTwoWorld%dArtwork" % (index + 6)
		island.texture = world_info.texture
		island.position = world_info.center
		island.scale = world_info.scale
		panel.add_child(island)
		_add_page_two_world_card(index + 6, str(world_info.name), Vector2(17.0 + index * 252.0, 391.0))
	var unlock_banner := Sprite2D.new()
	unlock_banner.name = "WorldUnlockBanner"
	unlock_banner.texture = WORLD_UNLOCK_BANNER
	unlock_banner.position = Vector2(640, 584)
	unlock_banner.scale = Vector2(0.30, 0.30)
	panel.add_child(unlock_banner)

	var title := _label("MORE WORLDS", 43, Color("#fff3bb"))
	title.name = "WorldSelectPageTwoTitle"
	title.position = Vector2(430, 24)
	title.size = Vector2(420, 60)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_outline_color", Color("#63331c"))
	title.add_theme_constant_override("outline_size", 6)
	panel.add_child(title)
	var subtitle := _label("FIVE NEW ADVENTURES", 20, Color("#e2f8ff"))
	subtitle.position = Vector2(460, 82)
	subtitle.size = Vector2(360, 34)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(subtitle)

	var coin_panel := Panel.new()
	coin_panel.name = "PageTwoCoinCounter"
	coin_panel.position = Vector2(28, 22)
	coin_panel.size = Vector2(230, 58)
	var coin_style := StyleBoxFlat.new()
	coin_style.bg_color = Color("#162443", 0.9)
	coin_style.border_color = Color("#ffd55a")
	coin_style.set_border_width_all(3)
	coin_style.set_corner_radius_all(26)
	coin_panel.add_theme_stylebox_override("panel", coin_style)
	panel.add_child(coin_panel)
	var coin_label := _label("●  %d" % SaveManager.total_coins, 27, Color("#fff6d2"))
	coin_label.position = Vector2(15, 2)
	coin_label.size = Vector2(205, 52)
	coin_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coin_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	coin_label.add_theme_color_override("font_color", Color("#ffd95b"))
	coin_panel.add_child(coin_label)
	_add_home_menu_button("PageTwoMusicButton", "♫", "", Vector2(1085, 18), Vector2(74, 74), Color("#667bb3"), Color("#172446"), Color("#c7d5ff"), _toggle_music, 38, 0, 37.0)
	_add_home_menu_button("PageTwoSoundButton", "◖))", "", Vector2(1180, 18), Vector2(74, 74), Color("#667bb3"), Color("#172446"), Color("#c7d5ff"), _toggle_sfx, 23, 0, 37.0)
	_add_home_menu_button("PageTwoBackButton", "◀", "BACK", Vector2(24, 617), Vector2(196, 82), Color("#bd6cff"), Color("#4f16be"), Color("#e3c1ff"), _show_main_menu, 31, 21, 34.0)
	_add_world_page_navigation()

func _add_page_two_world_card(world_id: int, world_name: String, card_position: Vector2) -> void:
	var card := Button.new()
	card.name = "World%dComingSoonCard" % world_id
	card.position = card_position
	card.size = Vector2(230, 112)
	card.text = world_name + "\nCOMING SOON"
	card.focus_mode = Control.FOCUS_NONE
	card.add_theme_font_size_override("font_size", 21)
	card.add_theme_color_override("font_color", Color("#fff4d8"))
	card.add_theme_color_override("font_hover_color", Color.WHITE)
	card.add_theme_color_override("font_pressed_color", Color("#ffe58c"))
	card.add_theme_color_override("font_outline_color", Color("#3d2633"))
	card.add_theme_constant_override("outline_size", 3)
	var base_style := StyleBoxFlat.new()
	base_style.bg_color = Color("#17283e", 0.86)
	base_style.border_color = Color("#f1c46e", 0.95)
	base_style.set_border_width_all(3)
	base_style.set_corner_radius_all(20)
	base_style.shadow_color = Color(0.02, 0.08, 0.16, 0.55)
	base_style.shadow_size = 8
	var hover_style := base_style.duplicate() as StyleBoxFlat
	hover_style.bg_color = Color("#294768", 0.95)
	card.add_theme_stylebox_override("normal", base_style)
	card.add_theme_stylebox_override("hover", hover_style)
	card.add_theme_stylebox_override("pressed", base_style)
	card.add_theme_stylebox_override("focus", base_style)
	card.pressed.connect(func(): _show_toast("WORLD %d IS COMING SOON" % world_id, 1.5))
	panel.add_child(card)

func _add_world_page_navigation() -> void:
	var page_label := _label("PAGE %d / 2" % world_select_page, 19, Color("#fff4d8"))
	page_label.name = "WorldSelectPageIndicator"
	page_label.position = Vector2(590, 632) if world_select_page == 1 else Vector2(960, 632)
	page_label.size = Vector2(100, 50)
	page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	page_label.add_theme_color_override("font_outline_color", Color("#18253b"))
	page_label.add_theme_constant_override("outline_size", 3)
	panel.add_child(page_label)
	if world_select_page == 1:
		_add_home_menu_button("WorldSelectNextPage", "▶", "NEXT", Vector2(697, 621), Vector2(105, 72), Color("#67dcff"), Color("#1764ad"), Color("#c7f5ff"), func(): _show_world_select(2), 24, 14, 30.0)
	else:
		_add_home_menu_button("WorldSelectPreviousPage", "◀", "PREVIOUS", Vector2(1072, 621), Vector2(172, 72), Color("#67dcff"), Color("#1764ad"), Color("#c7f5ff"), func(): _show_world_select(1), 24, 13, 30.0)

func _add_world_star_count(world_id: int, center: Vector2) -> void:
	var first_level := LevelManager.get_world_start_level(world_id)
	var earned_stars := 0
	for global_level_id in range(first_level, first_level + LevelManager.LEVELS_PER_WORLD):
		earned_stars += int(SaveManager.best_stars.get(str(global_level_id), 0))
	var counter := Panel.new()
	counter.name = "World%dStarCount" % world_id
	counter.position = center - Vector2(49, 16)
	counter.size = Vector2(98, 32)
	counter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#58331e", 0.94)
	style.border_color = Color("#f2bd53", 0.8)
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	counter.add_theme_stylebox_override("panel", style)
	var label := _label("★ %d / 15" % earned_stars, 17, Color("#fff0a8"))
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	counter.add_child(label)
	panel.add_child(counter)

func _add_world_open_badge(world_id: int, center: Vector2) -> void:
	var badge := Panel.new()
	badge.name = "World%dOpenBadge" % world_id
	badge.position = center - Vector2(43, 24)
	badge.size = Vector2(86, 48)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#187d57", 0.96)
	style.border_color = Color("#ffe16b")
	style.set_border_width_all(3)
	style.set_corner_radius_all(18)
	style.shadow_color = Color("#17251b", 0.45)
	style.shadow_size = 7
	style.shadow_offset = Vector2(0, 3)
	badge.add_theme_stylebox_override("panel", style)
	var label := _label("OPEN", 17, Color.WHITE)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.add_child(label)
	panel.add_child(badge)

func _request_world(world_id: int) -> void:
	var first_level := LevelManager.get_world_start_level(world_id)
	if first_level == 0:
		return
	if SaveManager.unlocked_level < first_level:
		_show_toast("COMPLETE %s TO UNLOCK" % LevelManager.get_world_name(world_id - 1).to_upper(), 1.6)
		return
	_show_level_select(world_id)

func _show_level_select(world_id: int = 0) -> void:
	if world_id > 0:
		selected_world_id = world_id
	_dispose_level_world()
	_dispose_level_select_screen()
	state = "level_select"
	_clear_ui()
	var screen_scene := load("res://scenes/levels/level_select_screen.tscn") as PackedScene
	if screen_scene == null:
		push_error("Unable to load level selection screen.")
		_show_world_select()
		return
	var screen_instance := screen_scene.instantiate()
	if screen_instance == null or not screen_instance is CanvasLayer:
		push_error("Unable to create level selection screen.")
		_show_world_select()
		return
	level_select_screen = screen_instance as CanvasLayer
	var layout := level_select_screen.get_node_or_null("LevelSelectLayout")
	if layout == null:
		push_error("Level selection screen has no layout root.")
		level_select_screen.queue_free()
		level_select_screen = null
		_show_world_select()
		return
	add_child(level_select_screen)
	layout.connect("back_requested", _on_level_select_back)
	layout.connect("home_requested", _on_level_select_home)
	layout.connect("play_level_requested", _on_level_select_play)
	layout.call("configure", LevelManager.call("get_world_level_resources", selected_world_id), SaveManager)

func _on_level_select_back() -> void:
	_dispose_level_select_screen()
	_show_world_select()

func _on_level_select_home() -> void:
	_dispose_level_select_screen()
	_show_main_menu()

func _on_level_select_play(level_id: int) -> void:
	if level_id < 1 or level_id > LevelManager.levels.size():
		return
	_dispose_level_select_screen()
	start_level(level_id)

func _dispose_level_select_screen() -> void:
	if is_instance_valid(level_select_screen):
		level_select_screen.queue_free()
	level_select_screen = null

func _show_settings(from_pause: bool = false) -> void:
	state = "settings"
	_clear_ui()
	_screen_background()
	_add_button("BACK", Vector2(35, 28), Vector2(135, 50), _return_to_pause_menu if from_pause else _show_main_menu, 20)
	var title := _label("SETTINGS", 48, Color("#fff0db"))
	title.position = Vector2(0, 100)
	title.size.x = 1280
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(title)
	var music := _label("MUSIC VOLUME", 22, Color("#fff4e7"))
	music.position = Vector2(370, 240)
	panel.add_child(music)
	settings_music = HSlider.new()
	settings_music.position = Vector2(550, 240)
	settings_music.size = Vector2(360, 40)
	settings_music.min_value = 0
	settings_music.max_value = 1
	settings_music.step = 0.05
	settings_music.value = SaveManager.music_volume
	settings_music.value_changed.connect(func(v: float): SaveManager.music_volume = v; get_node("/root/AudioManager").set_music_volume(v); SaveManager.save_progress())
	panel.add_child(settings_music)
	var sfx := _label("SOUND FX", 22, Color("#fff4e7"))
	sfx.position = Vector2(370, 320)
	panel.add_child(sfx)
	settings_sfx = HSlider.new()
	settings_sfx.position = Vector2(550, 320)
	settings_sfx.size = Vector2(360, 40)
	settings_sfx.min_value = 0
	settings_sfx.max_value = 1
	settings_sfx.step = 0.05
	settings_sfx.value = SaveManager.sfx_volume
	settings_sfx.value_changed.connect(func(v: float): SaveManager.sfx_volume = v; SaveManager.save_progress())
	panel.add_child(settings_sfx)
	_add_button("DONE", Vector2(510, 430), Vector2(260, 60), _show_main_menu, 24)

func _show_about() -> void:
	state = "about"
	_clear_ui()
	_screen_background()
	_add_button("BACK", Vector2(35, 28), Vector2(135, 50), _show_main_menu, 20)
	var title := _label("ABOUT LAVA RUNNER", 42, Color("#fff0db"))
	title.position = Vector2(0, 190)
	title.size.x = 1280
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(title)
	var body := _label("A volcanic platform runner built with Godot 4.6.3.\nCollect coins, avoid hazards and make it to the gate!", 22, Color("#fff4e7"))
	body.position = Vector2(250, 280)
	body.size = Vector2(780, 100)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(body)

func start_level(level: int) -> void:
	if level < 1 or level > LevelManager.levels.size(): return
	_dispose_level_select_screen()
	current_level = level
	level_data = LEVELS[level - 1]
	selected_world_id = int(level_data.get("world_id", 1))
	level_length = float(level_data.length)
	run_score = 0
	run_coins = 0
	crystals = 0
	level_time = 0.0
	state = "playing"
	_clear_ui()
	if is_instance_valid(world): world.queue_free()
	world = Node2D.new()
	world.name = "LevelWorld"
	add_child(world)
	_build_level_world()
	player = PLAYER_SCRIPT.new()
	player.name = "Player"
	player.position = start_position
	player.run_speed = float(level_data.speed)
	player.art_scale = get_viewport_rect().size.y / 207.0 if selected_world_id == 1 and int(level_data.get("world_level", 1)) == 1 else 1.0
	player.run_started = false
	player.died.connect(_on_player_died)
	player.damaged.connect(func(_health: int): _update_hud())
	world.add_child(player)
	camera = Camera2D.new()
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 5.0
	camera.limit_left = 0
	camera.limit_right = int(level_length + 200)
	camera.limit_top = 0
	camera.limit_bottom = 720
	camera.position = Vector2(400, -137)
	player.add_child(camera)
	camera.make_current()
	_build_hud()

func _build_level_world() -> void:
	var world_id := int(level_data.get("world_id", 1))
	var world_level := int(level_data.get("world_level", current_level))
	var bg := Node2D.new()
	bg.name = "ParallaxBackdrop"
	world.add_child(bg)
	var sky := Polygon2D.new()
	sky.polygon = PackedVector2Array([Vector2(0,0),Vector2(level_length + 2000,0),Vector2(level_length + 2000,720),Vector2(0,720)])
	var sky_colors := [Color("#422b32"), Color("#c17b45"), Color("#7aa9cc"), Color("#42694d"), Color("#292244")]
	var mountain_palettes := [
		[Color("#3c2632"), Color("#30232f"), Color("#241d2a")],
		[Color("#9b6039"), Color("#774b36"), Color("#533b36")],
		[Color("#6687aa"), Color("#4d719a"), Color("#34537b")],
		[Color("#31583e"), Color("#274934"), Color("#1e382d")],
		[Color("#443568"), Color("#332852"), Color("#24203d")]
	]
	var ground_colors := [Color("#cc321d"), Color("#c87b35"), Color("#3aaacb"), Color("#34834c"), Color("#6150a4")]
	var ground_wave_colors := [Color("#ff9c28"), Color("#f2bc5b"), Color("#a9f3ff"), Color("#8dd35d"), Color("#c197ff")]
	sky.color = sky_colors[world_id - 1]
	bg.add_child(sky)
	var parallax_layers: Array[Parallax2D] = []
	var scales := [0.18, 0.38, 0.68]
	for layer_index in range(3):
		var parallax := Parallax2D.new()
		parallax.name = "MountainLayer%d" % layer_index
		parallax.scroll_scale = Vector2(scales[layer_index], 0.0)
		parallax.repeat_size = Vector2(level_length + 2200.0, 0.0)
		bg.add_child(parallax)
		parallax_layers.append(parallax)
	for layer in range(3):
		for i in range(13):
			var mountain := Polygon2D.new()
			var x := float(i) * 540.0 - 100.0
			var height := 175.0 + float((i * 79 + layer * 37) % 170)
			mountain.polygon = PackedVector2Array([Vector2(x,620),Vector2(x+180,620-height),Vector2(x+330,620),Vector2(x+430,620-height*0.6),Vector2(x+540,620)])
			mountain.color = mountain_palettes[world_id - 1][layer]
			parallax_layers[layer].add_child(mountain)
	if world_id == 1 and world_level == 3:
		var cave_roof := Polygon2D.new()
		cave_roof.polygon = PackedVector2Array([Vector2(0,0),Vector2(level_length+1000,0),Vector2(level_length+1000,110),Vector2(0,140)])
		cave_roof.color = Color("#12121c")
		bg.add_child(cave_roof)
		for i in range(18):
			var stalactite := Polygon2D.new()
			var sx := float(i) * 315.0 + 80.0
			var sh := 45.0 + float((i * 53) % 90)
			stalactite.polygon = PackedVector2Array([Vector2(sx,92),Vector2(sx+38,94),Vector2(sx+19,92+sh)])
			stalactite.color = Color("#34303d")
			bg.add_child(stalactite)
	for i in range(45 if world_level == 5 else 35):
		var ember := Polygon2D.new()
		ember.polygon = PackedVector2Array([Vector2(-2,-2),Vector2(2,-2),Vector2(2,2),Vector2(-2,2)])
		ember.position = Vector2(100 + i * 167, 170 + float((i * 61) % 340))
		ember.color = ground_wave_colors[world_id - 1].lerp(Color.WHITE, 0.2)
		ember.color.a = 0.55
		bg.add_child(ember)
	if world_id == 1 and world_level == 1:
		for background_piece in bg.get_children():
			background_piece.visible = false
		var volcanic_parallax := Parallax2D.new()
		volcanic_parallax.name = "VolcanicArtwork"
		volcanic_parallax.scroll_scale = Vector2(0.025, 0.0)
		volcanic_parallax.repeat_size = Vector2(1280.0, 0.0)
		bg.add_child(volcanic_parallax)
		var volcanic_art := Sprite2D.new()
		volcanic_art.name = "VolcanicLandscape"
		volcanic_art.texture = LEVEL_ONE_VOLCANO_BACKGROUND
		volcanic_art.centered = false
		volcanic_art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		volcanic_art.scale = Vector2(1280.0 / LEVEL_ONE_VOLCANO_BACKGROUND.get_width(), 720.0 / LEVEL_ONE_VOLCANO_BACKGROUND.get_height())
		volcanic_parallax.add_child(volcanic_art)
	var lava := Polygon2D.new()
	lava.name = "LavaRiver"
	lava.polygon = PackedVector2Array([Vector2(0,615),Vector2(level_length + 2000,615),Vector2(level_length + 2000,950),Vector2(0,950)])
	lava.color = ground_colors[world_id - 1]
	world.add_child(lava)
	for i in range(int(level_length / 130.0)):
		var wave := Polygon2D.new()
		var x := float(i) * 130.0
		wave.polygon = PackedVector2Array([Vector2(x,613),Vector2(x+32,601),Vector2(x+65,613),Vector2(x+96,600),Vector2(x+130,613),Vector2(x+130,622),Vector2(x,622)])
		wave.color = ground_wave_colors[world_id - 1]
		world.add_child(wave)
	for platform_data in level_data.platforms:
		var movement_axis := str(platform_data[4]) if platform_data.size() > 4 else "horizontal"
		var travel_distance := float(platform_data[5]) if platform_data.size() > 5 else 62.0
		var cycle_speed := float(platform_data[6]) if platform_data.size() > 6 else 1.15
		var phase_offset := float(platform_data[7]) if platform_data.size() > 7 else 0.0
		var platform_skin := str(platform_data[8]) if platform_data.size() > 8 else ""
		_add_platform(float(platform_data[0]), float(platform_data[1]), float(platform_data[2]), str(platform_data[3]), movement_axis, travel_distance, cycle_speed, phase_offset, platform_skin)
	var coin_size := 20.0 if world_id == 1 and world_level == 1 else 13.0
	for coin_data in level_data.coins:
		_spawn_object("coin", Vector2(coin_data[0], coin_data[1]), coin_size)
	for hazard in level_data.hazards:
		_spawn_hazard(Vector2(hazard[0], hazard[1]), str(hazard[2]))
	for box in level_data.get("boxes", []):
		_add_box_obstacle(float(box[0]), float(box[1]), float(box[2]), float(box[3]))
	for enemy in level_data.enemies:
		var obj := _spawn_object(str(enemy[2]), Vector2(enemy[0], enemy[1]), 20.0)
		obj.patrol_left = float(enemy[0]) - 85.0
		obj.patrol_right = float(enemy[0]) + 85.0
		obj.patrol_speed = 64.0 if str(enemy[2]) == "enemy" else 92.0
	for powerup in level_data.powerups:
		_spawn_object(str(powerup[2]), Vector2(powerup[0], powerup[1]), 17.0)
	if world_level >= 3:
		for c in [[780,410],[1840,430],[2920,420],[4080,420]]:
			_spawn_object("crystal", Vector2(c[0], c[1]), 14.0)
	if world_id == 1 and world_level == 5:
		var boss := _spawn_object("volcano_boss", Vector2(level_length - 400.0, 444.0), 42.0)
		boss.name = "VolcanoBoss"
	if world_id == 1 and world_level == 4:
		_spawn_object("candy", Vector2(2150.0, 397.0), 15.0)
		_spawn_object("candy", Vector2(3100.0, 412.0), 15.0)
	if world_id == 1 and world_level == 5:
		_spawn_object("candy", Vector2(850.0, 388.0), 15.0)
		_spawn_object("candy", Vector2(2350.0, 388.0), 15.0)
		_spawn_object("candy", Vector2(3850.0, 388.0), 15.0)
	var gate := _spawn_object("gate", Vector2(level_length - 110.0, 445.0), 28.0)
	gate.name = "FinishGate"
	var start_x := 235.0 if world_id == 1 and world_level == 1 else 95.0
	var start_offset := 23.0 if world_id == 1 and world_level == 1 else 75.0
	start_position = Vector2(start_x, float(level_data.platforms[0][1]) - start_offset)

func _add_platform(x: float, top: float, width: float, kind: String, movement_axis: String = "horizontal", travel_distance: float = 62.0, cycle_speed: float = 1.15, phase_offset: float = 0.0, platform_skin: String = "") -> void:
	var rock_colors := [Color("#51444b"), Color("#896143"), Color("#49617f"), Color("#455b3e"), Color("#40385e")]
	var rock_top_colors := [Color("#78676a"), Color("#b48854"), Color("#83b8d7"), Color("#719457"), Color("#8272b7")]
	var safe_top_colors := [Color("#79a74a"), Color("#d6aa5c"), Color("#a6edf5"), Color("#76bd52"), Color("#a389df")]
	var world_index := selected_world_id - 1
	var world_level := int(level_data.get("world_level", current_level))
	if platform_skin.is_empty() and selected_world_id == 1 and world_level == 1 and kind in ["grass", "rock"]:
		platform_skin = "block_grass"
	if platform_skin.is_empty() and selected_world_id == 3 and kind in ["grass", "moving"]:
		platform_skin = "kenney_snow"
	var platform: Node2D = MOVING_PLATFORM_SCRIPT.new() if kind == "moving" else StaticBody2D.new()
	platform.name = "Platform_" + kind
	platform.position = Vector2(x + width * 0.5, top + 24)
	if platform is LavaMovingPlatform:
		var moving_platform := platform as LavaMovingPlatform
		moving_platform.movement_axis = movement_axis
		moving_platform.travel_distance = travel_distance
		moving_platform.cycle_speed = cycle_speed
		moving_platform.phase_offset = phase_offset
	platform.add_to_group("platforms")
	var shape_node := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(width, 52)
	shape_node.shape = shape
	platform.add_child(shape_node)
	var rock := Polygon2D.new()
	rock.polygon = PackedVector2Array([Vector2(-width/2,-24),Vector2(-width/2+18,-30),Vector2(-width/2+45,-25),Vector2(width/2-35,-28),Vector2(width/2,-23),Vector2(width/2-8,48),Vector2(-width/2+10,48)])
	rock.color = rock_colors[world_index] if kind == "grass" else rock_colors[world_index].darkened(0.28)
	platform.add_child(rock)
	var top_edge := Polygon2D.new()
	top_edge.polygon = PackedVector2Array([Vector2(-width/2,-25),Vector2(-width/2+45,-27),Vector2(-width/2+88,-24),Vector2(width/2-34,-25),Vector2(width/2,-21),Vector2(width/2,-16),Vector2(-width/2,-17)])
	top_edge.color = safe_top_colors[world_index] if kind == "grass" else rock_top_colors[world_index]
	if platform_skin == "block_grass":
		var tile_count := maxi(1, ceili(width / 64.0))
		for tile_index in range(tile_count):
			var tile := Sprite2D.new()
			tile.texture = BLOCK_GRASS_TEXTURE
			tile.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			tile.position = Vector2(-width * 0.5 + (float(tile_index) + 0.5) * width / tile_count, 11.0)
			tile.scale.x = width / tile_count / 64.0
			platform.add_child(tile)
	elif platform_skin in ["kenney_grass", "kenney_snow"]:
		var tile_path := "res://assets/kenney/kenney_pixel-platformer/Tiles/tile_0000.png" if platform_skin == "kenney_grass" else "res://assets/kenney/kenney_tiny-ski/Tiles/tile_0000.png"
		var terrain_tile := load(tile_path) as Texture2D
		if terrain_tile != null:
			var tile_count := maxi(1, ceili(width / 36.0))
			for tile_index in range(tile_count):
				var tile := Sprite2D.new()
				tile.texture = terrain_tile
				tile.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				tile.position = Vector2(-width * 0.5 + (float(tile_index) + 0.5) * width / tile_count, -8.0)
				tile.scale = Vector2(width / tile_count / 18.0, 2.0)
				platform.add_child(tile)
	else:
		platform.add_child(top_edge)
	if kind == "grass" and selected_world_id in [1, 4] and platform_skin != "block_grass":
		for j in range(int(width / 105.0)):
			var tuft := Line2D.new()
			tuft.width = 3
			tuft.default_color = safe_top_colors[world_index].lightened(0.25)
			tuft.points = PackedVector2Array([Vector2(-width/2 + 36 + j*100, -30),Vector2(-width/2 + 39 + j*100,-39)])
			platform.add_child(tuft)
	if kind == "crumble":
		platform.set_meta("crumbling", true)
	var platform_position := platform.position
	world.add_child(platform)
	if kind == "crumble":
		var sensor := Area2D.new()
		sensor.name = "CrumbleTrigger"
		sensor.position = Vector2(platform_position.x, top - 3.0)
		var sensor_shape := CollisionShape2D.new()
		var sensor_rect := RectangleShape2D.new()
		sensor_rect.size = Vector2(width, 22.0)
		sensor_shape.shape = sensor_rect
		sensor.add_child(sensor_shape)
		world.add_child(sensor)
		var platform_ref: WeakRef = weakref(platform)
		sensor.body_entered.connect(func(body: Node2D):
			var live_platform := platform_ref.get_ref() as Node2D
			if body is RunnerPlayer and is_instance_valid(live_platform) and not live_platform.get_meta("triggered", false):
				live_platform.set_meta("triggered", true)
				var timer := get_tree().create_timer(0.7)
				timer.timeout.connect(func():
					var platform_to_remove := platform_ref.get_ref() as Node2D
					if is_instance_valid(platform_to_remove):
						platform_to_remove.queue_free()
				)
		)

func _add_box_obstacle(center_x: float, ground_y: float, width: float, height: float) -> void:
	var box := StaticBody2D.new()
	box.name = "BoxObstacle"
	box.position = Vector2(center_x, ground_y - height * 0.5)
	box.add_to_group("obstacles")
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(width, height)
	collision.shape = shape
	box.add_child(collision)
	if selected_world_id == 1 and int(level_data.get("world_level", current_level)) == 1:
		var crate := Sprite2D.new()
		crate.name = "KenneyWoodenCrate"
		crate.texture = BLOCK_CRATE_TEXTURE
		crate.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		crate.scale = Vector2(width / 24.0, height / 28.0)
		box.add_child(crate)
		world.add_child(box)
		return
	var face := Polygon2D.new()
	face.polygon = PackedVector2Array([
		Vector2(-width * 0.5, -height * 0.5), Vector2(width * 0.5, -height * 0.5),
		Vector2(width * 0.5, height * 0.5), Vector2(-width * 0.5, height * 0.5)
	])
	face.color = Color("#a65c32")
	box.add_child(face)
	var top_highlight := Line2D.new()
	top_highlight.width = 4.0
	top_highlight.default_color = Color("#e49a4b")
	top_highlight.points = PackedVector2Array([Vector2(-width * 0.5 + 2, -height * 0.5 + 2), Vector2(width * 0.5 - 2, -height * 0.5 + 2)])
	box.add_child(top_highlight)
	var seam := Line2D.new()
	seam.width = 2.0
	seam.default_color = Color("#70402f")
	seam.points = PackedVector2Array([Vector2(-width * 0.5 + 3, 0), Vector2(width * 0.5 - 3, 0)])
	box.add_child(seam)
	world.add_child(box)

func _spawn_object(kind: String, pos: Vector2, size: float) -> WorldObject:
	var obj: WorldObject = OBJECT_SCRIPT.new()
	obj.name = kind.capitalize()
	obj.position = pos
	obj.configure(kind, size)
	obj.world_theme = str(level_data.get("theme", "volcano"))
	obj.set_collision_debug(collision_debug_enabled)
	obj.touched.connect(_on_object_touched)
	world.add_child(obj)
	return obj

func _spawn_hazard(pos: Vector2, kind: String) -> void:
	var hazard: WorldObject = OBJECT_SCRIPT.new()
	hazard.name = "Hazard_" + kind
	hazard.position = pos
	hazard.configure("fire_hazard" if kind == "fire" else "rockfall_hazard", 23.0)
	hazard.world_theme = str(level_data.get("theme", "volcano"))
	hazard.set_collision_debug(collision_debug_enabled)
	hazard.touched.connect(_on_hazard_touched)
	world.add_child(hazard)
	if kind == "rockfall":
		var warning := Label.new()
		warning.text = "▼"
		warning.position = pos + Vector2(-12, -55)
		warning.add_theme_color_override("font_color", Color("#ffb34a"))
		warning.add_theme_font_size_override("font_size", 28)
		world.add_child(warning)

func _on_hazard_touched(_object: WorldObject, actor: Node2D) -> void:
	if actor is RunnerPlayer: actor.take_damage()

func _on_object_touched(object: WorldObject, actor: Node2D) -> void:
	if not actor is RunnerPlayer: return
	match object.kind:
		"coin":
			run_coins += 1
			run_score += 100
			get_node("/root/AudioManager").play_tone(880.0, 0.07)
			_show_toast("+ COIN", 0.45)
		"candy":
			run_score += 200
			get_node("/root/AudioManager").play_tone(1040.0, 0.1)
			_show_toast("SWEET BONUS +200", 0.65)
		"crystal":
			crystals += 1
			run_score += 250
			get_node("/root/AudioManager").play_tone(1080.0, 0.13)
			_show_toast("CRYSTAL +250", 0.65)
		"shield", "speed", "magnet":
			actor.activate_powerup(object.kind, 7.0)
			_show_toast(object.kind.to_upper() + " ACTIVATED", 1.2)
		"enemy", "fire_enemy":
			if actor.velocity.y > 80.0 and actor.global_position.y < object.global_position.y - 8.0:
				object.consume()
				actor.velocity.y = -330.0
				run_score += 200
			else:
				actor.take_damage()
		"volcano_boss":
			if actor.velocity.y > 80.0 and actor.global_position.y < object.global_position.y - object.size * 0.35:
				object.boss_hit_points -= 1
				actor.velocity.y = -390.0
				run_score += 300
				get_node("/root/AudioManager").play_tone(280.0 + object.boss_hit_points * 70.0, 0.12)
				if object.boss_hit_points <= 0:
					object.consume()
					_show_toast("VOLCANO GUARD DEFEATED!", 1.7)
				else:
					object.queue_redraw()
					_show_toast("BOSS HIT  •  %d LEFT" % object.boss_hit_points, 0.8)
			else:
				actor.take_damage()
		"gate":
			_complete_level()
	var final_boss_blocks_gate := object.kind == "gate" and is_instance_valid(world.get_node_or_null("VolcanoBoss"))
	if object.kind != "volcano_boss" and not final_boss_blocks_gate:
		object.consume()
	_update_hud()

func _build_hud() -> void:
	_clear_ui()
	var top := _card(Vector2(24, 18), Vector2(380, 104))
	panel.add_child(top)
	var level_label := _label("LEVEL %02d  •  %s" % [int(level_data.get("world_level", current_level)), level_data.name], 19, Color("#ffca6a"))
	level_label.position = Vector2(42, 28)
	level_label.size = Vector2(344, 28)
	panel.add_child(level_label)
	hud_hearts_label = _label("♥ ♥ ♥", 25, Color("#ff3848"))
	hud_hearts_label.position = Vector2(42, 60)
	hud_hearts_label.size = Vector2(128, 36)
	panel.add_child(hud_hearts_label)
	hud_label = _label("COINS 0   SCORE 00000", 17, Color("#fff4e7"))
	hud_label.position = Vector2(170, 65)
	hud_label.size = Vector2(218, 30)
	panel.add_child(hud_label)
	progress_bar = ProgressBar.new()
	progress_bar.position = Vector2(390, 35)
	progress_bar.size = Vector2(450, 18)
	progress_bar.max_value = level_length
	progress_bar.show_percentage = false
	panel.add_child(progress_bar)
	power_label = _label("", 18, Color("#65e8e8"))
	power_label.position = Vector2(390, 64)
	power_label.size = Vector2(450, 28)
	panel.add_child(power_label)
	_add_button("Ⅱ", Vector2(1170, 24), Vector2(76, 66), _show_pause, 30)
	var viewport_size := get_viewport_rect().size
	var touch_size := clampf(viewport_size.y * 0.12, 70.0, 90.0)
	var bottom_margin := viewport_size.y * 0.08
	var side_margin := viewport_size.x * 0.035
	var touch_dimensions := Vector2(touch_size, touch_size)
	var touch_left := _add_touch_control("◀", Vector2(side_margin, -bottom_margin - touch_size), touch_dimensions, Vector2(0.0, 1.0))
	touch_left.button_down.connect(func():
		_begin_run()
		Input.action_press("ui_left")
	)
	touch_left.button_up.connect(func(): Input.action_release("ui_left"))
	var touch_right := _add_touch_control("▶", Vector2(side_margin + touch_size + 14.0, -bottom_margin - touch_size), touch_dimensions, Vector2(0.0, 1.0))
	touch_right.button_down.connect(func():
		_begin_run()
		Input.action_press("ui_right")
	)
	touch_right.button_up.connect(func(): Input.action_release("ui_right"))
	touch_jump = _add_touch_control("▲", Vector2(-side_margin - touch_size, -bottom_margin - touch_size), touch_dimensions, Vector2.ONE)
	touch_jump.button_down.connect(func():
		_begin_run()
		Input.action_press("jump")
	)
	touch_jump.button_up.connect(func(): Input.action_release("jump"))
	if not player.run_started:
		start_prompt = _add_start_prompt()
	_update_hud()

func _add_start_prompt() -> Button:
	var button := Button.new()
	button.name = "TapToStartPrompt"
	button.text = "TAP TO START"
	button.position = Vector2(465, 535)
	button.size = Vector2(350, 72)
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 27)
	button.add_theme_color_override("font_color", Color("#fff4e7"))
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color("#ffdf8a"))
	button.add_theme_color_override("font_shadow_color", Color("#17121d"))
	button.add_theme_constant_override("shadow_offset_x", 2)
	button.add_theme_constant_override("shadow_offset_y", 3)
	button.pivot_offset = button.size * 0.5
	for style_name in ["normal", "hover", "pressed", "focus", "disabled"]:
		button.add_theme_stylebox_override(style_name, StyleBoxEmpty.new())
	button.pressed.connect(_begin_run)
	button.pressed.connect(func(): get_node("/root/AudioManager").play_tone(550.0, 0.055))
	panel.add_child(button)
	var pop := button.create_tween().set_loops()
	pop.tween_property(button, "scale", Vector2(1.045, 1.06), 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pop.tween_property(button, "scale", Vector2.ONE, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	pop.tween_interval(1.0)
	return button

func _begin_run() -> void:
	if state != "playing" or not is_instance_valid(player) or player.run_started:
		return
	player.begin_run()
	if is_instance_valid(start_prompt):
		start_prompt.queue_free()
	start_prompt = null
	if selected_world_id == 1 and int(level_data.get("world_level", 1)) == 1 and enable_tutorial_prompts:
		_tutorial_sequence()
	elif is_instance_valid(world.get_node_or_null("VolcanoBoss")):
		_show_toast("JUMP ON THE VOLCANO GUARD 3 TIMES", 1.8)
	else:
		_show_toast("REACH THE GATE", 1.7)

func _update_hud() -> void:
	if not is_instance_valid(hud_label) or not is_instance_valid(player): return
	var hearts := ""
	for i in range(player.health): hearts += "♥ "
	for i in range(player.max_health - player.health): hearts += "♡ "
	if is_instance_valid(hud_hearts_label):
		hud_hearts_label.text = hearts.strip_edges()
	hud_label.text = "COINS %d   SCORE %05d" % [run_coins, run_score]
	if is_instance_valid(progress_bar): progress_bar.value = player.position.x
	if is_instance_valid(power_label):
		var active := "SHIELD" if player.shield_hits > 0 else ("MAGNET" if player.magnet_time > 0.0 else ("SPEED BOOST" if player.speed_multiplier > 1.0 else ""))
		power_label.text = active

func _show_pause() -> void:
	if state != "playing": return
	state = "paused"
	get_tree().paused = true
	if is_instance_valid(toast):
		toast.visible = false
	_clear_ui()
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.06, 0.04, 0.08, 0.78)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.add_child(shade)
	var viewport_size := get_viewport_rect().size
	var pause_scale := minf(viewport_size.y * 0.82 / 309.0, viewport_size.x * 0.44 / 230.0)
	var artwork_size := Vector2(230.0, 309.0) * pause_scale
	var artwork_origin := (viewport_size - artwork_size) * 0.5
	var artwork := TextureRect.new()
	artwork.name = "PauseMenuArtwork"
	artwork.texture = PAUSE_MENU_ART
	artwork.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	artwork.stretch_mode = TextureRect.STRETCH_SCALE
	artwork.position = artwork_origin
	artwork.size = artwork_size
	artwork.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(artwork)
	_add_pause_hotspot("PauseClose", Vector2(178, 0), Vector2(48, 42), artwork_origin, pause_scale, _resume)
	_add_pause_hotspot("PauseResume", Vector2(30, 44), Vector2(157, 45), artwork_origin, pause_scale, _resume)
	_add_pause_hotspot("PauseReplay", Vector2(30, 100), Vector2(157, 45), artwork_origin, pause_scale, func(): _resume(); start_level(current_level))
	_add_pause_hotspot("PauseMap", Vector2(30, 157), Vector2(157, 44), artwork_origin, pause_scale, func(): _resume(); _show_level_select())
	_add_pause_hotspot("PauseSettings", Vector2(30, 213), Vector2(157, 45), artwork_origin, pause_scale, _show_pause_settings)

func _add_pause_hotspot(hotspot_name: String, artwork_pos: Vector2, artwork_size: Vector2, artwork_origin: Vector2, scale: float, callback: Callable) -> Button:
	var button := Button.new()
	button.name = hotspot_name
	button.text = ""
	button.focus_mode = Control.FOCUS_NONE
	button.position = artwork_origin + artwork_pos * scale
	button.size = artwork_size * scale
	for style_name in ["normal", "hover", "pressed", "focus"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color(1.0, 1.0, 1.0, 0.0)
		style.border_color = Color(1.0, 1.0, 1.0, 0.0)
		style.set_border_width_all(0)
		button.add_theme_stylebox_override(style_name, style)
	button.pressed.connect(callback)
	panel.add_child(button)
	return button

func _show_pause_settings() -> void:
	get_tree().paused = false
	_show_settings(true)
	get_tree().paused = true

func _return_to_pause_menu() -> void:
	get_tree().paused = false
	state = "playing"
	_show_pause()

func _resume() -> void:
	get_tree().paused = false
	state = "playing"
	_build_hud()

func _on_player_died() -> void:
	if state != "playing": return
	state = "game_over"
	if is_instance_valid(player): player.set_physics_process(false)
	_clear_ui()
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.06, 0.03, 0.07, 0.9)
	panel.add_child(shade)
	var title := _label("GAME OVER", 58, Color("#ff735d"))
	title.position = Vector2(0, 140)
	title.size.x = 1280
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(title)
	_add_result_summary()
	_add_button("RETRY", Vector2(410, 440), Vector2(220, 64), func(): start_level(current_level), 24)
	_add_button("STAGES", Vector2(650, 440), Vector2(220, 64), _show_level_select, 24)

func _complete_level() -> void:
	if state != "playing": return
	if is_instance_valid(world) and is_instance_valid(world.get_node_or_null("VolcanoBoss")):
		_show_toast("DEFEAT THE VOLCANO GUARD FIRST", 1.5)
		return
	state = "level_complete"
	if is_instance_valid(player): player.set_physics_process(false)
	var performance_score := run_score
	var completion_bonus := maxi(0, 1500 - int(level_time * 10.0))
	run_score += completion_bonus + crystals * 100
	var thresholds: Array = level_data.get("star_thresholds", [300, 800])
	var stars := 1
	if performance_score >= int(thresholds[0]): stars = 2
	if performance_score >= int(thresholds[1]): stars = 3
	SaveManager.complete_level(current_level, run_score, run_coins, stars)
	_clear_ui()
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.06, 0.04, 0.08, 0.86)
	panel.add_child(shade)
	var final_level := int(level_data.get("world_level", 1)) == LevelManager.LEVELS_PER_WORLD
	var title := _label("WORLD COMPLETE!" if final_level else "LEVEL COMPLETE!", 51, Color("#ffd34e"))
	title.position = Vector2(0, 125)
	title.size.x = 1280
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(title)
	_add_result_summary(completion_bonus, stars)
	_add_button("REPLAY", Vector2(270, 455), Vector2(210, 64), func(): start_level(current_level), 22)
	_add_button("LEVELS", Vector2(510, 455), Vector2(210, 64), _show_level_select, 22)
	if current_level < LevelManager.levels.size():
		_add_button("NEXT LEVEL", Vector2(750, 455), Vector2(260, 64), func(): start_level(current_level + 1), 22)
	else:
		_add_button("WORLD MAP", Vector2(750, 455), Vector2(260, 64), _show_world_select, 22)

func _add_result_summary(bonus: int = 0, stars: int = 0) -> void:
	var rating := "     RATING  " + "★".repeat(stars) + "☆".repeat(3 - stars) if stars > 0 else ""
	var summary := _label("SCORE  %05d     COINS  %d     CRYSTALS  %d%s%s" % [run_score, run_coins, crystals, "     BONUS +%d" % bonus if bonus > 0 else "", rating], 24, Color("#fff4e7"))
	summary.position = Vector2(0, 320)
	summary.size.x = 1280
	summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(summary)

func _show_toast(message: String, duration: float) -> void:
	if not is_instance_valid(toast): return
	toast.text = message
	toast.visible = true
	var timer := get_tree().create_timer(duration)
	timer.timeout.connect(func(): if is_instance_valid(toast): toast.visible = false)

func _dispose_level_world() -> void:
	get_tree().paused = false
	if is_instance_valid(world):
		world.queue_free()
		world = null

func _tutorial_sequence() -> void:
	for message in ["TAP TO JUMP", "COLLECT COINS", "REACH THE GATE"]:
		if state != "playing": return
		toast.text = message
		toast.visible = true
		var timer := get_tree().create_timer(1.6)
		await timer.timeout
		if is_instance_valid(toast): toast.visible = false

func _label(text_value: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text_value
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color("#17121d"))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 3)
	return label

func _noop() -> void:
	pass

func _add_touch_control(icon: String, pos: Vector2, dimensions: Vector2, anchor: Vector2) -> Button:
	var button := Button.new()
	button.text = icon
	button.anchor_left = anchor.x
	button.anchor_right = anchor.x
	button.anchor_top = anchor.y
	button.anchor_bottom = anchor.y
	button.offset_left = pos.x
	button.offset_top = pos.y
	button.offset_right = pos.x + dimensions.x
	button.offset_bottom = pos.y + dimensions.y
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 39)
	button.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 0.92))
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color("#ffdf8a"))
	for style_name in ["normal", "hover", "pressed", "focus", "disabled"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.14, 0.11, 0.17, 0.34)
		if style_name == "hover":
			style.bg_color = Color(0.3, 0.22, 0.24, 0.48)
		elif style_name == "pressed":
			style.bg_color = Color(0.65, 0.3, 0.18, 0.52)
		style.border_color = Color(1.0, 0.95, 0.9, 0.72)
		style.set_border_width_all(2)
		style.set_corner_radius_all(int(dimensions.x * 0.5))
		button.add_theme_stylebox_override(style_name, style)
	button.pressed.connect(func(): get_node("/root/AudioManager").play_tone(550.0, 0.055))
	panel.add_child(button)
	return button

func _card(pos: Vector2, dimensions: Vector2) -> Panel:
	var item := Panel.new()
	item.position = pos
	item.size = dimensions
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#211d29")
	style.border_color = Color("#67505a")
	style.set_border_width_all(2)
	style.set_corner_radius_all(18)
	style.content_margin_left = 15
	style.content_margin_right = 15
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	item.add_theme_stylebox_override("panel", style)
	return item

func _add_button(text_value: String, pos: Vector2, dimensions: Vector2, callback: Callable, font_size: int = 24, disabled: bool = false, parent: Control = null) -> Button:
	var button := Button.new()
	button.text = text_value
	button.position = pos
	button.size = dimensions
	button.disabled = disabled
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", Color("#fff4e7"))
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color("#ffdf8a"))
	for style_name in ["normal", "hover", "pressed", "disabled"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("#a9472b") if style_name != "disabled" else Color("#464047")
		if style_name == "hover": style.bg_color = Color("#d96531")
		if style_name == "pressed": style.bg_color = Color("#823a30")
		style.border_color = Color("#ffbe54")
		style.set_border_width_all(3)
		style.set_corner_radius_all(16)
		style.content_margin_left = 10
		style.content_margin_right = 10
		button.add_theme_stylebox_override(style_name, style)
	button.pressed.connect(callback)
	button.pressed.connect(func(): get_node("/root/AudioManager").play_tone(550.0, 0.055))
	(panel if parent == null else parent).add_child(button)
	return button
