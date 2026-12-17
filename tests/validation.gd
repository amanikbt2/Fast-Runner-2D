extends SceneTree

func _initialize() -> void:
	call_deferred("run_validation")

func run_validation() -> void:
	var validation_save_path := "user://lava_runner_validation.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(validation_save_path))
	var first_save = load("res://scripts/core/save_manager.gd").new()
	root.add_child(first_save)
	first_save.save_path = validation_save_path
	first_save.unlocked_level = 1
	first_save.completed.clear()
	first_save.best_scores.clear()
	first_save.best_coins.clear()
	first_save.best_stars.clear()
	first_save.total_coins = 0
	first_save.load_progress()
	first_save.complete_level(1, 1234, 5, 2)
	var reopened_save = load("res://scripts/core/save_manager.gd").new()
	root.add_child(reopened_save)
	reopened_save.save_path = validation_save_path
	reopened_save.load_progress()
	assert(reopened_save.unlocked_level == 2, "Level completion did not persist unlock")
	assert(reopened_save.completed.has(1), "Completion record did not persist")
	assert(int(reopened_save.best_scores.get("1", 0)) == 1234, "Best score did not persist")
	assert(int(reopened_save.best_stars.get("1", 0)) == 2, "Star rating did not persist")
	assert(int(reopened_save.total_coins) == 5, "Total coins did not persist")
	first_save.free()
	reopened_save.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(validation_save_path))
	var packed := load("res://scenes/main/main.tscn") as PackedScene
	assert(packed != null, "Main scene failed to load")
	var game := packed.instantiate()
	game.set("enable_tutorial_prompts", false)
	root.add_child(game)
	await process_frame
	assert(root.get_node("LevelManager").levels.size() == 5, "Five level definitions should load")
	for level in root.get_node("LevelManager").levels:
		var platforms: Array = level.platforms
		for index in range(1, platforms.size()):
			var previous: Array = platforms[index - 1]
			var next: Array = platforms[index]
			var horizontal_gap: float = float(next[0]) - (float(previous[0]) + float(previous[2]))
			var rise: float = float(previous[1]) - float(next[1])
			assert(horizontal_gap <= 280.0, "%s has a platform gap beyond the estimated jump range" % level.name)
			assert(rise <= 120.0, "%s has a platform rise beyond the estimated jump height" % level.name)
	assert(game.get("state") == "splash", "Splash screen did not initialize")
	var splash_layer: CanvasLayer = game.get("splash_screen")
	assert(is_instance_valid(splash_layer), "Dedicated splash scene did not load")
	var splash_layout: Control = splash_layer.get_node("SplashLayout")
	assert(splash_layout.get_node("GameTitle").text == "FAST RUNNER", "Splash title is incorrect")
	assert(splash_layout.get_node("GameSubtitle").text == "THE VOLCANIC LANDS", "Splash subtitle is missing")
	var splash_tap := InputEventScreenTouch.new()
	splash_tap.pressed = true
	splash_layout.call("_input", splash_tap)
	await create_timer(0.35).timeout
	assert(game.get("state") == "menu", "Main menu did not open")
	assert(game.get("panel").get_node_or_null("HomeScreenArtwork") != null, "Supplied home artwork was not applied")
	var home_buttons: Array[Node] = game.get("panel").find_children("*", "Button", true, false)
	assert(home_buttons.size() == 8, "Home screen buttons and icon hit areas are missing")
	for button in home_buttons:
		if button is Button and button.position == Vector2(490, 581):
			button.emit_signal("pressed")
			break
	assert(game.get("state") == "world_select", "Home PLAY hit area did not open world selection")
	await process_frame
	assert(game.get("panel").get_node_or_null("WorldSelectArtwork") != null, "World map artwork was not applied")
	var world_buttons: Array[Node] = game.get("panel").find_children("*", "Button", true, false)
	assert(world_buttons.size() == 9, "World map hit areas are missing")
	for button in world_buttons:
		if button is Button and button.position == Vector2(44, 216):
			button.emit_signal("pressed")
			break
	assert(game.get("state") == "level_select", "Volcanic Lands hotspot did not open levels")
	game.call("_show_world_select")
	assert(game.get("state") == "world_select", "World selection did not open")
	var saved_unlock_level: int = root.get_node("SaveManager").unlocked_level
	root.get_node("SaveManager").unlocked_level = 1
	game.call("_show_level_select")
	assert(game.get("state") == "level_select", "Level selection did not open")
	var level_screen: CanvasLayer = game.get("level_select_screen")
	assert(is_instance_valid(level_screen), "Checkpoint map scene did not load")
	var level_layout: Control = level_screen.get_node("LevelSelectLayout")
	assert(root.get_node("LevelManager").level_resources.size() == 5, "Five reusable level resources should load")
	var previous_speed := 0.0
	for level_resource in root.get_node("LevelManager").level_resources:
		var current_speed := float(level_resource.definition.speed)
		assert(current_speed > previous_speed, "World 1 stage speeds should rise from simple to challenging")
		previous_speed = current_speed
	var first_definition: Dictionary = root.get_node("LevelManager").levels[0]
	assert(first_definition.hazards.is_empty() and first_definition.enemies.is_empty(), "Level 1 should remain a gentle introduction")
	for later_index in range(1, 5):
		var later_definition: Dictionary = root.get_node("LevelManager").levels[later_index]
		assert(not later_definition.hazards.is_empty() or not later_definition.enemies.is_empty(), "Later stages should introduce obstacles")
		assert(not later_definition.powerups.is_empty(), "Later stages should include power-ups")
	assert(level_layout.get_node_or_null("Level_01_Hotspot") != null, "First checkpoint is missing")
	assert(level_layout.get_node_or_null("Level_05_Hotspot") != null, "Final checkpoint is missing")
	assert(level_layout.get_node_or_null("LevelPreview") == null, "Level selection should not show a preview popup")
	var locked_level_two := level_layout.get_node("Level_02_Hotspot") as Button
	locked_level_two.emit_signal("pressed")
	assert(game.get("state") == "level_select", "A locked checkpoint must not start gameplay")
	var level_one_hotspot := level_layout.get_node("Level_01_Hotspot") as Button
	level_one_hotspot.emit_signal("pressed")
	assert(game.get("state") == "playing" and game.get("current_level") == 1, "Selecting level 1 did not start gameplay directly")
	var waiting_player: RunnerPlayer = game.get("player")
	assert(not waiting_player.run_started, "Level should wait for the player's start input")
	assert(is_instance_valid(game.get("start_prompt")), "Tap to start prompt is missing")
	var waiting_x := waiting_player.position.x
	for _frame in range(4): await physics_frame
	assert(waiting_player.position.x == waiting_x and game.get("level_time") == 0.0, "Player or level timer started before input")
	(game.get("start_prompt") as Button).emit_signal("pressed")
	assert(waiting_player.run_started, "TAP TO START did not begin gameplay")
	root.get_node("SaveManager").unlocked_level = saved_unlock_level
	game.call("_show_world_select")
	game.call("_show_settings")
	assert(game.get("state") == "settings", "Settings did not open")
	root.get_node("SaveManager").unlocked_level = 5
	for level_id in range(1, 6):
		game.call("start_level", level_id)
		await process_frame
		await physics_frame
		var player: RunnerPlayer = game.get("player")
		assert(is_instance_valid(player), "Level %d did not create player" % level_id)
		assert(not player.run_started, "Level %d should wait for a start input" % level_id)
		var stopped_x := player.position.x
		for _wait_frame in range(3): await physics_frame
		assert(player.position.x == stopped_x, "Level %d started running without input" % level_id)
		if level_id == 1:
			(game.get("start_prompt") as Button).emit_signal("pressed")
		else:
			game.call("_begin_run")
		assert(player.run_started, "Level %d did not begin after the start prompt" % level_id)
		assert(game.get("world").get_node_or_null("FinishGate") != null, "Level %d has no finish gate" % level_id)
		var expected_platforms := 4 if level_id == 1 else 5
		assert(game.get("world").find_children("*", "StaticBody2D", true, false).size() >= expected_platforms, "Level %d has insufficient platforms" % level_id)
		if level_id >= 4:
			assert(game.get("world").find_children("*", "AnimatableBody2D", true, false).size() > 0, "Moving platform is missing")
		if level_id == 4:
			var crumble_sensor := game.get("world").find_child("CrumbleTrigger", true, false) as Area2D
			var crumble_platform: Node2D
			for platform in get_nodes_in_group("platforms"):
				if platform.get_parent() == game.get("world") and platform.get_meta("crumbling", false):
					crumble_platform = platform
					break
			assert(is_instance_valid(crumble_sensor) and is_instance_valid(crumble_platform), "Crumble platform regression setup failed")
			crumble_platform.queue_free()
			await process_frame
			crumble_sensor.body_entered.emit(player)
		if level_id == 1:
			player.position = Vector2(220.0, 497.0)
			player.velocity = Vector2.ZERO
			await physics_frame
			player.jump_buffer_left = 0.12
			await physics_frame
			assert(player.velocity.y < 0.0, "Jump input did not launch player")
			assert(player.jumps_used == 1, "First jump count is incorrect")
			player.jump_buffer_left = 0.12
			await physics_frame
			assert(player.velocity.y < 0.0 and player.jumps_used == 2, "Second midair jump did not launch")
			player.jump_buffer_left = 0.12
			await physics_frame
			assert(player.jumps_used == 2 and player.velocity.y > player.jump_velocity, "Player received more than two jumps before landing")
			var previous_x := player.position.x
			Input.action_press("ui_right")
			for _frame in range(8): await physics_frame
			Input.action_release("ui_right")
			assert(player.position.x > previous_x, "Right movement did not advance player")
		var coin: WorldObject
		for object in get_nodes_in_group("world_objects"):
			if object is WorldObject and object.kind == "coin" and object.get_parent() == game.get("world"):
				coin = object
				break
		assert(is_instance_valid(coin), "Level %d has no coin to collect" % level_id)
		game.call("_on_object_touched", coin, player)
		assert(game.get("run_coins") == 1, "Coin collection did not update level count")
		assert(game.get("run_score") >= 100, "Coin collection did not update score")
		player.activate_powerup("shield")
		assert(player.shield_hits == 1, "Shield power-up failed")
		var health_before: int = player.health
		player.invulnerable = 0.0
		player.take_damage()
		assert(player.health == health_before, "Shield did not block damage")
		player.invulnerable = 0.0
		player.take_damage()
		assert(player.health == health_before - 1, "Damage did not reduce health")
		player.activate_powerup("speed", 0.1)
		assert(player.speed_multiplier > 1.0, "Speed power-up failed")
		game.call("_show_pause")
		assert(paused, "Pause screen did not pause tree")
		assert(not game.get("toast").visible, "Gameplay toast should not cover the pause art")
		assert(game.get("panel").get_node_or_null("PauseMenuArtwork") != null, "Reference pause artwork was not applied")
		for hotspot_name in ["PauseClose", "PauseResume", "PauseReplay", "PauseMap", "PauseSettings"]:
			assert(game.get("panel").get_node_or_null(hotspot_name) is Button, "Pause control %s is missing" % hotspot_name)
		if level_id == 1:
			game.call("_show_pause_settings")
			assert(paused and game.get("state") == "settings", "Pause settings did not remain paused")
			for button in game.get("panel").find_children("*", "Button", true, false):
				if button is Button and button.text == "BACK":
					button.emit_signal("pressed")
					break
			assert(paused and game.get("state") == "paused", "Pause settings BACK did not return to pause: state=%s paused=%s" % [game.get("state"), paused])
		game.call("_resume")
		assert(not paused, "Resume did not unpause tree")
	game.call("start_level", 1)
	game.call("_begin_run")
	game.call("_on_player_died")
	assert(game.get("state") == "game_over", "Death did not show the game-over screen")
	var returned_to_stages := false
	for button in game.get("panel").find_children("*", "Button", true, false):
		if button is Button and button.text == "STAGES":
			button.emit_signal("pressed")
			returned_to_stages = true
			break
	assert(returned_to_stages and game.get("state") == "level_select", "Death screen did not return to stages")
	var progress_manager: Node = root.get_node("SaveManager")
	var progress_backup := {
		"save_path": progress_manager.save_path,
		"unlocked_level": progress_manager.unlocked_level,
		"completed": progress_manager.completed.duplicate(),
		"best_scores": progress_manager.best_scores.duplicate(true),
		"best_coins": progress_manager.best_coins.duplicate(true),
		"best_stars": progress_manager.best_stars.duplicate(true),
		"total_coins": progress_manager.total_coins
	}
	progress_manager.save_path = validation_save_path
	progress_manager.unlocked_level = 1
	progress_manager.completed.clear()
	progress_manager.best_scores.clear()
	progress_manager.best_coins.clear()
	progress_manager.best_stars.clear()
	progress_manager.total_coins = 0
	game.call("start_level", 1)
	game.call("_begin_run")
	game.set("run_score", 900)
	game.set("run_coins", 3)
	game.call("_complete_level")
	assert(game.get("state") == "level_complete", "Finish flow did not open results screen")
	assert(progress_manager.unlocked_level == 2, "Finishing level 1 did not unlock level 2")
	assert(progress_manager.completed.has(1), "Finishing a level did not record completion")
	assert(int(progress_manager.best_scores.get("1", 0)) >= 900, "Level result did not save score")
	for completed_level in range(2, 6):
		game.call("start_level", completed_level)
		game.call("_begin_run")
		game.set("run_score", completed_level * 1000)
		game.set("run_coins", 2)
		if completed_level == 5:
			var final_boss: WorldObject = game.get("world").get_node("VolcanoBoss")
			final_boss.boss_hit_points = 1
			var boss_player: RunnerPlayer = game.get("player")
			boss_player.global_position = final_boss.global_position + Vector2(0.0, -final_boss.size * 0.6)
			boss_player.velocity = Vector2(0.0, 100.0)
			game.call("_on_object_touched", final_boss, boss_player)
			await process_frame
		game.call("_complete_level")
		assert(game.get("state") == "level_complete", "Level %d did not complete" % completed_level)
		assert(progress_manager.unlocked_level == mini(completed_level + 1, 5), "Level %d unlock progression is incorrect" % completed_level)
	var world_complete_visible := false
	for label in game.get("panel").find_children("*", "Label", true, false):
		if label is Label and label.text == "WORLD COMPLETE!":
			world_complete_visible = true
			break
	assert(world_complete_visible, "Level 5 should finish World 1")
	progress_manager.save_path = progress_backup.save_path
	progress_manager.unlocked_level = progress_backup.unlocked_level
	progress_manager.completed = progress_backup.completed
	progress_manager.best_scores = progress_backup.best_scores
	progress_manager.best_coins = progress_backup.best_coins
	progress_manager.best_stars = progress_backup.best_stars
	progress_manager.total_coins = progress_backup.total_coins
	DirAccess.remove_absolute(ProjectSettings.globalize_path(validation_save_path))
	game.call("_show_main_menu")
	game.queue_free()
	await process_frame
	for _frame in range(130): await process_frame
	print("VALIDATION_OK: project, 5 level builds, player, finish gates, coin scoring, power-ups and pause/resume")
	quit(0)
