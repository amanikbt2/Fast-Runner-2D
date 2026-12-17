extends Node2D

const PLAYER_SCRIPT := preload("res://scripts/player/player.gd")
const OBJECT_SCRIPT := preload("res://scripts/worlds/world_object.gd")
const MOVING_PLATFORM_SCRIPT := preload("res://scripts/worlds/moving_platform.gd")
const HOME_BACKGROUND := preload("res://assets/backgrounds/home_screen.png")
const WORLD_SELECT_BACKGROUND := preload("res://assets/backgrounds/world_select.png")
const PAUSE_MENU_ART := preload("res://assets/backgrounds/pause_menu.png")
var LEVELS: Array[Dictionary] = []

var state: String = "splash"
var current_level: int = 1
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
			if player.position.x >= level_length - 140.0:
				_complete_level()
		_update_hud()
	if state == "playing" and Input.is_action_just_pressed("pause"):
		_show_pause()
	if state == "playing" and Input.is_action_just_pressed("restart"):
		start_level(current_level)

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
	_add_coin_count_overlay()
	_home_hotspot(Vector2(490, 581), Vector2(320, 120), _show_world_select)
	_home_hotspot(Vector2(112, 594), Vector2(178, 105), _show_world_select)
	_home_hotspot(Vector2(292, 594), Vector2(187, 105), _show_settings)
	_home_hotspot(Vector2(825, 594), Vector2(185, 105), _show_about)
	_home_hotspot(Vector2(1008, 594), Vector2(170, 105), func(): get_tree().quit())
	_home_hotspot(Vector2(1088, 14), Vector2(78, 78), _toggle_music)
	_home_hotspot(Vector2(1183, 14), Vector2(78, 78), _toggle_sfx)
	_home_hotspot(Vector2(185, 18), Vector2(60, 65), func(): _show_toast("COIN SHOP COMING SOON", 1.4))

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
	_show_world_select() if return_to_world_select else _show_main_menu()

func _toggle_sfx() -> void:
	var return_to_world_select := state == "world_select"
	SaveManager.sfx_volume = 0.0 if SaveManager.sfx_volume > 0.0 else 0.8
	SaveManager.save_progress()
	_show_world_select() if return_to_world_select else _show_main_menu()

func _show_world_select() -> void:
	_dispose_level_world()
	_dispose_level_select_screen()
	state = "world_select"
	_clear_ui()
	var background := TextureRect.new()
	background.name = "WorldSelectArtwork"
	background.texture = WORLD_SELECT_BACKGROUND
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_SCALE
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(background)
	_home_hotspot(Vector2(24, 617), Vector2(196, 82), _show_main_menu)
	# Invisible hit areas line up with the controls printed into the map artwork.
	_home_hotspot(Vector2(204, 14), Vector2(60, 70), func(): _show_toast("COIN SHOP COMING SOON", 1.4))
	_home_hotspot(Vector2(1088, 14), Vector2(78, 78), _toggle_music)
	_home_hotspot(Vector2(1183, 14), Vector2(78, 78), _toggle_sfx)
	_home_hotspot(Vector2(44, 216), Vector2(290, 210), _show_level_select)
	_home_hotspot(Vector2(426, 347), Vector2(123, 107), func(): _show_toast("DESERT DASH COMING SOON", 1.4))
	_home_hotspot(Vector2(669, 343), Vector2(145, 110), func(): _show_toast("ICE REALM COMING SOON", 1.4))
	_home_hotspot(Vector2(950, 335), Vector2(169, 115), func(): _show_toast("JUNGLE RUINS COMING SOON", 1.4))
	_home_hotspot(Vector2(1140, 329), Vector2(130, 120), func(): _show_toast("SPACE RUN COMING SOON", 1.4))

func _show_level_select() -> void:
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
	layout.call("configure", LevelManager.call("get_level_resources"), SaveManager)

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
	var bg := Node2D.new()
	bg.name = "ParallaxBackdrop"
	world.add_child(bg)
	var sky := Polygon2D.new()
	sky.polygon = PackedVector2Array([Vector2(0,0),Vector2(level_length + 2000,0),Vector2(level_length + 2000,720),Vector2(0,720)])
	var sky_colors := [Color("#422b32"), Color("#30222b"), Color("#191722"), Color("#382027"), Color("#35151d")]
	sky.color = sky_colors[current_level - 1]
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
			mountain.color = [Color("#3c2632"),Color("#30232f"),Color("#241d2a")][layer]
			parallax_layers[layer].add_child(mountain)
	if current_level == 3:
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
	for i in range(45 if current_level == 5 else 35):
		var ember := Polygon2D.new()
		ember.polygon = PackedVector2Array([Vector2(-2,-2),Vector2(2,-2),Vector2(2,2),Vector2(-2,2)])
		ember.position = Vector2(100 + i * 167, 170 + float((i * 61) % 340))
		ember.color = Color("#ff8b32", 0.55)
		bg.add_child(ember)
	var lava := Polygon2D.new()
	lava.name = "LavaRiver"
	lava.polygon = PackedVector2Array([Vector2(0,615),Vector2(level_length + 2000,615),Vector2(level_length + 2000,950),Vector2(0,950)])
	lava.color = Color("#cc321d")
	world.add_child(lava)
	for i in range(int(level_length / 130.0)):
		var wave := Polygon2D.new()
		var x := float(i) * 130.0
		wave.polygon = PackedVector2Array([Vector2(x,613),Vector2(x+32,601),Vector2(x+65,613),Vector2(x+96,600),Vector2(x+130,613),Vector2(x+130,622),Vector2(x,622)])
		wave.color = Color("#ff9c28")
		world.add_child(wave)
	for platform_data in level_data.platforms:
		_add_platform(float(platform_data[0]), float(platform_data[1]), float(platform_data[2]), str(platform_data[3]))
	for coin_data in level_data.coins:
		_spawn_object("coin", Vector2(coin_data[0], coin_data[1]), 13.0)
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
	if current_level >= 3:
		for c in [[780,410],[1840,430],[2920,420],[4080,420]]:
			_spawn_object("crystal", Vector2(c[0], c[1]), 14.0)
	var gate := _spawn_object("gate", Vector2(level_length - 110.0, 445.0), 28.0)
	gate.name = "FinishGate"
	start_position = Vector2(95, float(level_data.platforms[0][1]) - 75)

func _add_platform(x: float, top: float, width: float, kind: String) -> void:
	var platform: Node2D = MOVING_PLATFORM_SCRIPT.new() if kind == "moving" else StaticBody2D.new()
	platform.name = "Platform_" + kind
	platform.position = Vector2(x + width * 0.5, top + 24)
	platform.add_to_group("platforms")
	var shape_node := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(width, 52)
	shape_node.shape = shape
	platform.add_child(shape_node)
	var rock := Polygon2D.new()
	rock.polygon = PackedVector2Array([Vector2(-width/2,-24),Vector2(-width/2+18,-30),Vector2(-width/2+45,-25),Vector2(width/2-35,-28),Vector2(width/2,-23),Vector2(width/2-8,48),Vector2(-width/2+10,48)])
	rock.color = Color("#51444b") if kind == "grass" else Color("#39333c")
	platform.add_child(rock)
	var top_edge := Polygon2D.new()
	top_edge.polygon = PackedVector2Array([Vector2(-width/2,-25),Vector2(-width/2+45,-27),Vector2(-width/2+88,-24),Vector2(width/2-34,-25),Vector2(width/2,-21),Vector2(width/2,-16),Vector2(-width/2,-17)])
	top_edge.color = Color("#79a74a") if kind == "grass" else Color("#78676a")
	platform.add_child(top_edge)
	if kind == "grass":
		for j in range(int(width / 105.0)):
			var tuft := Line2D.new()
			tuft.width = 3
			tuft.default_color = Color("#a0ca5d")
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
	obj.touched.connect(_on_object_touched)
	world.add_child(obj)
	return obj

func _spawn_hazard(pos: Vector2, kind: String) -> void:
	var hazard: WorldObject = OBJECT_SCRIPT.new()
	hazard.name = "Hazard_" + kind
	hazard.position = pos
	hazard.configure("fire_hazard" if kind == "fire" else "rockfall_hazard", 23.0)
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
		"gate":
			_complete_level()
	object.consume()
	_update_hud()

func _build_hud() -> void:
	_clear_ui()
	var top := _card(Vector2(24, 18), Vector2(360, 104))
	panel.add_child(top)
	var level_label := _label("LEVEL %02d  •  %s" % [current_level, level_data.name], 19, Color("#ffca6a"))
	level_label.position = Vector2(42, 28)
	level_label.size = Vector2(330, 28)
	panel.add_child(level_label)
	hud_label = _label("♥ ♥ ♥     COINS 0     SCORE 0", 19, Color("#fff4e7"))
	hud_label.position = Vector2(42, 64)
	hud_label.size = Vector2(340, 34)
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
	var touch_left := _add_touch_control("◀", Vector2(40, 560), Vector2(82, 82))
	touch_left.button_down.connect(func():
		_begin_run()
		Input.action_press("ui_left")
	)
	touch_left.button_up.connect(func(): Input.action_release("ui_left"))
	var touch_right := _add_touch_control("▶", Vector2(138, 560), Vector2(82, 82))
	touch_right.button_down.connect(func():
		_begin_run()
		Input.action_press("ui_right")
	)
	touch_right.button_up.connect(func(): Input.action_release("ui_right"))
	touch_jump = _add_touch_control("▲", Vector2(1158, 556), Vector2(92, 92))
	touch_jump.button_down.connect(func():
		_begin_run()
		Input.action_press("jump")
	)
	touch_jump.button_up.connect(func(): Input.action_release("jump"))
	if not player.run_started:
		start_prompt = _add_button("TAP TO START", Vector2(465, 535), Vector2(350, 72), _begin_run, 25)
	_update_hud()

func _begin_run() -> void:
	if state != "playing" or not is_instance_valid(player) or player.run_started:
		return
	player.begin_run()
	if is_instance_valid(start_prompt):
		start_prompt.queue_free()
	start_prompt = null
	if current_level == 1 and enable_tutorial_prompts:
		_tutorial_sequence()
	else:
		_show_toast("REACH THE GATE", 1.7)

func _update_hud() -> void:
	if not is_instance_valid(hud_label) or not is_instance_valid(player): return
	var hearts := ""
	for i in range(player.health): hearts += "♥ "
	for i in range(player.max_health - player.health): hearts += "♡ "
	hud_label.text = "%s  COINS %d  SCORE %05d" % [hearts, run_coins, run_score]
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
	var final_level := current_level == LevelManager.levels.size()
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

func _add_touch_control(icon: String, pos: Vector2, dimensions: Vector2) -> Button:
	var button := Button.new()
	button.text = icon
	button.position = pos
	button.size = dimensions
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
