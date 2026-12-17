extends Node2D

const PLAYER_SCRIPT := preload("res://scripts/player/player.gd")
const OBJECT_SCRIPT := preload("res://scripts/worlds/world_object.gd")
const MOVING_PLATFORM_SCRIPT := preload("res://scripts/worlds/moving_platform.gd")
const HOME_BACKGROUND := preload("res://assets/backgrounds/home_volcano.png")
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
var panel: Control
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
	_screen_background()
	var title := _label("LAVA\nRUNNER", 76, Color("#fff0db"))
	title.position = Vector2(0, 140)
	title.size = Vector2(1280, 220)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	panel.add_child(title)
	var subtitle := _label("THE VOLCANIC LANDS", 24, Color("#ffb34a"))
	subtitle.position = Vector2(0, 370)
	subtitle.size.x = 1280
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(subtitle)
	_add_button("TAP TO START", Vector2(490, 500), Vector2(300, 68), _show_main_menu, 27)

func _show_main_menu() -> void:
	_dispose_level_world()
	state = "menu"
	_clear_ui()
	_home_background()
	_home_coin_counter()
	_home_icon_button(Vector2(1116, 24), "♫" if SaveManager.music_volume > 0.0 else "×", _toggle_music)
	_home_icon_button(Vector2(1190, 24), "◖))" if SaveManager.sfx_volume > 0.0 else "◖×", _toggle_sfx)
	_home_title("FAST", Vector2(355, 8), Vector2(590, 105), 84, Color("#f5f1ef"), Color("#312331"))
	_home_title("RUNNER", Vector2(330, 92), Vector2(630, 125), 100, Color("#ff9f0b"), Color("#651e13"))
	_home_character()
	_home_button("▶   PLAY", Vector2(490, 282), Vector2(300, 77), Color("#ffb817"), _show_world_select, 29)
	_home_button("◎   WORLDS", Vector2(493, 378), Vector2(294, 67), Color("#078fe8"), _show_world_select, 25)
	_home_button("⚙   SETTINGS", Vector2(493, 452), Vector2(294, 67), Color("#8539e8"), _show_settings, 24)
	_home_button("ⓘ   ABOUT", Vector2(493, 526), Vector2(294, 67), Color("#53c91a"), _show_about, 25)
	_home_button("⇥   EXIT", Vector2(493, 600), Vector2(294, 67), Color("#ec2922"), func(): get_tree().quit(), 25)

func _home_background() -> void:
	var background := TextureRect.new()
	background.name = "HomeVolcanoBackground"
	background.texture = HOME_BACKGROUND
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_SCALE
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(background)

func _home_title(text_value: String, pos: Vector2, dimensions: Vector2, font_size: int, color: Color, outline: Color) -> void:
	var title := _label(text_value, font_size, color)
	title.position = pos
	title.size = dimensions
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_outline_color", outline)
	title.add_theme_constant_override("outline_size", 8)
	title.add_theme_color_override("font_shadow_color", Color("#1b1420"))
	title.add_theme_constant_override("shadow_offset_x", 6)
	title.add_theme_constant_override("shadow_offset_y", 8)
	panel.add_child(title)

func _home_character() -> void:
	var hero: RunnerPlayer = PLAYER_SCRIPT.new()
	hero.name = "MenuRunner"
	hero.position = Vector2(188, 562)
	hero.scale = Vector2(3.1, 3.1)
	hero.run_speed = 0.0
	hero.set_physics_process(false)
	hero.set_process(false)
	hero.collision_layer = 0
	hero.collision_mask = 0
	panel.add_child(hero)

func _home_coin_counter() -> void:
	var counter := Panel.new()
	counter.position = Vector2(25, 25)
	counter.size = Vector2(175, 62)
	var counter_style := StyleBoxFlat.new()
	counter_style.bg_color = Color("#21182d", 0.95)
	counter_style.border_color = Color("#574261")
	counter_style.set_border_width_all(3)
	counter_style.set_corner_radius_all(29)
	counter_style.shadow_color = Color("#130d1d", 0.75)
	counter_style.shadow_size = 6
	counter_style.shadow_offset = Vector2(0, 4)
	counter.add_theme_stylebox_override("panel", counter_style)
	panel.add_child(counter)
	var coin := Panel.new()
	coin.position = Vector2(5, 3)
	coin.size = Vector2(56, 56)
	var coin_style := StyleBoxFlat.new()
	coin_style.bg_color = Color("#ffbb23")
	coin_style.border_color = Color("#ffe77a")
	coin_style.set_border_width_all(3)
	coin_style.set_corner_radius_all(28)
	coin.add_theme_stylebox_override("panel", coin_style)
	counter.add_child(coin)
	var coin_mark := _label("$", 31, Color("#fff4bd"))
	coin_mark.position = Vector2(0, 4)
	coin_mark.size = Vector2(56, 48)
	coin_mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coin_mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	coin_mark.add_theme_color_override("font_outline_color", Color("#d67a12"))
	coin_mark.add_theme_constant_override("outline_size", 2)
	coin.add_child(coin_mark)
	var count := _label(str(SaveManager.total_coins), 30, Color.WHITE)
	count.position = Vector2(72, 7)
	count.size = Vector2(92, 46)
	count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	counter.add_child(count)

func _home_icon_button(pos: Vector2, icon: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = icon
	button.position = pos
	button.size = Vector2(58, 58)
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 24)
	button.add_theme_color_override("font_color", Color("#fff8f1"))
	for style_name in ["normal", "hover", "pressed"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("#251b31", 0.94)
		if style_name == "hover": style.bg_color = Color("#40304c")
		if style_name == "pressed": style.bg_color = Color("#17111f")
		style.border_color = Color("#66516f")
		style.set_border_width_all(3)
		style.set_corner_radius_all(29)
		style.shadow_color = Color("#140e1d", 0.75)
		style.shadow_size = 5
		style.shadow_offset = Vector2(0, 3)
		button.add_theme_stylebox_override(style_name, style)
	button.pressed.connect(callback)
	panel.add_child(button)
	return button

func _home_button(text_value: String, pos: Vector2, dimensions: Vector2, color: Color, callback: Callable, font_size: int) -> void:
	var button := Button.new()
	button.text = text_value
	button.position = pos
	button.size = dimensions
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", Color("#fffdfb"))
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color("#fff1cf"))
	button.add_theme_color_override("font_shadow_color", Color("#572a20"))
	button.add_theme_constant_override("shadow_offset_x", 2)
	button.add_theme_constant_override("shadow_offset_y", 3)
	for style_name in ["normal", "hover", "pressed"]:
		var style := StyleBoxFlat.new()
		style.bg_color = color
		if style_name == "hover": style.bg_color = color.lightened(0.13)
		if style_name == "pressed": style.bg_color = color.darkened(0.13)
		style.border_color = Color("#342238")
		style.set_border_width_all(5)
		style.set_corner_radius_all(28)
		style.shadow_color = Color("#1b1020", 0.85)
		style.shadow_size = 8
		style.shadow_offset = Vector2(0, 6)
		style.content_margin_left = 12
		style.content_margin_right = 12
		button.add_theme_stylebox_override(style_name, style)
	button.pressed.connect(callback)
	button.pressed.connect(func(): get_node("/root/AudioManager").play_tone(550.0, 0.055))
	panel.add_child(button)

func _toggle_music() -> void:
	SaveManager.music_volume = 0.0 if SaveManager.music_volume > 0.0 else 0.7
	get_node("/root/AudioManager").set_music_volume(SaveManager.music_volume)
	SaveManager.save_progress()
	_show_main_menu()

func _toggle_sfx() -> void:
	SaveManager.sfx_volume = 0.0 if SaveManager.sfx_volume > 0.0 else 0.8
	SaveManager.save_progress()
	_show_main_menu()

func _show_world_select() -> void:
	_dispose_level_world()
	state = "world_select"
	_clear_ui()
	_screen_background()
	_add_button("BACK", Vector2(35, 28), Vector2(135, 50), _show_main_menu, 20)
	var title := _label("CHOOSE YOUR WORLD", 45, Color("#fff0db"))
	title.position = Vector2(0, 75)
	title.size.x = 1280
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(title)
	var card := _card(Vector2(310, 200), Vector2(660, 330))
	panel.add_child(card)
	var world_title := _label("WORLD 1  •  VOLCANIC LANDS", 33, Color("#ffb34a"))
	world_title.position = Vector2(350, 245)
	world_title.size.x = 580
	world_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(world_title)
	var desc := _label("%d fiery stages. Run, leap, collect and reach the gate." % LEVELS.size(), 21, Color("#fff4e7"))
	desc.position = Vector2(350, 310)
	desc.size.x = 580
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(desc)
	var progress := "Completed: %d / %d" % [SaveManager.completed.size(), LEVELS.size()]
	var prog := _label(progress, 21, Color("#d9c9be"))
	prog.position = Vector2(350, 355)
	prog.size.x = 580
	prog.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(prog)
	_add_button("ENTER WORLD", Vector2(485, 430), Vector2(310, 64), _show_level_select, 25)
	var locked := _label("WORLD 2  •  COMING SOON", 17, Color("#91878a"))
	locked.position = Vector2(0, 595)
	locked.size.x = 1280
	locked.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(locked)

func _show_level_select() -> void:
	_dispose_level_world()
	state = "level_select"
	_clear_ui()
	_screen_background()
	_add_button("BACK", Vector2(35, 28), Vector2(135, 50), _show_world_select, 20)
	var title := _label("VOLCANIC LANDS", 46, Color("#fff0db"))
	title.position = Vector2(0, 55)
	title.size.x = 1280
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(title)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(30, 150)
	scroll.size = Vector2(1220, 555)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	var cards := Control.new()
	cards.custom_minimum_size = Vector2(1170, ceil(float(LEVELS.size()) / 5.0) * 330.0 + 30.0)
	cards.size = cards.custom_minimum_size
	scroll.add_child(cards)
	for i in range(LEVELS.size()):
		var idx := i + 1
		var column := i % 5
		var row := int(i / 5)
		var x := 12.0 + float(column) * 230.0
		var y := 18.0 + float(row) * 330.0
		var card := _card(Vector2(x, y), Vector2(205, 315))
		cards.add_child(card)
		var is_locked := idx > SaveManager.unlocked_level
		var heading := _label("LEVEL %02d" % idx, 24, Color("#ffb34a"))
		heading.position = Vector2(x + 10, y + 32)
		heading.size = Vector2(185, 35)
		heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cards.add_child(heading)
		var name := _label(LEVELS[i].name, 17, Color("#fff4e7"))
		name.position = Vector2(x + 14, y + 87)
		name.size = Vector2(177, 62)
		name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cards.add_child(name)
		var status := "LOCKED" if is_locked else ("COMPLETE" if SaveManager.completed.has(idx) else "READY")
		var status_label := _label(status, 18, Color("#a59aa0") if is_locked else Color("#9cdb79"))
		status_label.position = Vector2(x + 10, y + 152)
		status_label.size = Vector2(185, 30)
		status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cards.add_child(status_label)
		var record := _label("BEST %05d" % int(SaveManager.best_scores.get(str(idx), 0)), 15, Color("#d9c9be"))
		record.position = Vector2(x + 10, y + 184)
		record.size = Vector2(185, 25)
		record.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cards.add_child(record)
		if not is_locked:
			_add_button("PLAY", Vector2(x + 32, y + 222), Vector2(141, 47), func(): start_level(idx), 20, false, cards)
		else:
			_add_button("LOCKED", Vector2(x + 32, y + 222), Vector2(141, 47), func(): _show_level_select(), 17, true, cards)

func _show_settings() -> void:
	state = "settings"
	_clear_ui()
	_screen_background()
	_add_button("BACK", Vector2(35, 28), Vector2(135, 50), _show_main_menu, 20)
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
	if level < 1 or level > LevelManager.levels.size() or level > SaveManager.unlocked_level: return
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
	if current_level == 1 and enable_tutorial_prompts:
		_tutorial_sequence()
	else:
		_show_toast("REACH THE GATE", 1.7)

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
		sensor.body_entered.connect(func(body: Node2D):
			if body is RunnerPlayer and not platform.get_meta("triggered", false):
				platform.set_meta("triggered", true)
				var timer := get_tree().create_timer(0.7)
				timer.timeout.connect(func(): if is_instance_valid(platform): platform.queue_free())
		)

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
	touch_jump = _add_button("JUMP", Vector2(1070, 565), Vector2(165, 105), func(): Input.action_press("jump"); get_tree().create_timer(0.12).timeout.connect(func(): Input.action_release("jump")), 25)
	touch_jump.button_down.connect(func(): Input.action_press("jump"))
	touch_jump.button_up.connect(func(): Input.action_release("jump"))
	_update_hud()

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
	_clear_ui()
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.06, 0.04, 0.08, 0.78)
	panel.add_child(shade)
	var title := _label("PAUSED", 54, Color("#fff0db"))
	title.position = Vector2(0, 145)
	title.size.x = 1280
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(title)
	_add_button("RESUME", Vector2(500, 260), Vector2(280, 58), _resume, 24)
	_add_button("RESTART", Vector2(500, 335), Vector2(280, 58), func(): _resume(); start_level(current_level), 24)
	_add_button("SETTINGS", Vector2(500, 410), Vector2(280, 58), _show_pause_settings, 24)
	_add_button("MAIN MENU", Vector2(500, 485), Vector2(280, 58), func(): _resume(); _show_main_menu(), 24)

func _show_pause_settings() -> void:
	get_tree().paused = false
	_show_settings()
	var back_buttons := panel.find_children("Button", "Button", true, false)
	for button in back_buttons:
		if button is Button and button.text == "BACK":
			button.pressed.disconnect(_show_main_menu)
			button.pressed.connect(_show_pause)
	get_tree().paused = true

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
	_add_button("LEVELS", Vector2(650, 440), Vector2(220, 64), _show_level_select, 24)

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
	SaveManager.complete_level(current_level, run_score, run_coins)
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
