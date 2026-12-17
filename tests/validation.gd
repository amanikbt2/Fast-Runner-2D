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
	first_save.total_coins = 0
	first_save.load_progress()
	first_save.complete_level(1, 1234, 5)
	var reopened_save = load("res://scripts/core/save_manager.gd").new()
	root.add_child(reopened_save)
	reopened_save.save_path = validation_save_path
	reopened_save.load_progress()
	assert(reopened_save.unlocked_level == 2, "Level completion did not persist unlock")
	assert(reopened_save.completed.has(1), "Completion record did not persist")
	assert(int(reopened_save.best_scores.get("1", 0)) == 1234, "Best score did not persist")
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
	game.call("_show_main_menu")
	await process_frame
	assert(game.get("state") == "menu", "Main menu did not open")
	assert(game.get("panel").get_node_or_null("HomeScreenArtwork") != null, "Supplied home artwork was not applied")
	var home_buttons: Array[Node] = game.get("panel").find_children("*", "Button", true, false)
	assert(home_buttons.size() == 8, "Home screen buttons and icon hit areas are missing")
	for button in home_buttons:
		if button is Button and button.position == Vector2(440, 270):
			button.emit_signal("pressed")
			break
	assert(game.get("state") == "world_select", "Home PLAY hit area did not open world selection")
	game.call("_show_world_select")
	assert(game.get("state") == "world_select", "World selection did not open")
	game.call("_show_level_select")
	assert(game.get("state") == "level_select", "Level selection did not open")
	game.call("_show_settings")
	assert(game.get("state") == "settings", "Settings did not open")
	root.get_node("SaveManager").unlocked_level = 5
	for level_id in range(1, 6):
		game.call("start_level", level_id)
		await process_frame
		await physics_frame
		var player: RunnerPlayer = game.get("player")
		assert(is_instance_valid(player), "Level %d did not create player" % level_id)
		assert(game.get("world").get_node_or_null("FinishGate") != null, "Level %d has no finish gate" % level_id)
		assert(game.get("world").find_children("*", "StaticBody2D", true, false).size() >= 5, "Level %d has insufficient platforms" % level_id)
		if level_id >= 4:
			assert(game.get("world").find_children("*", "AnimatableBody2D", true, false).size() > 0, "Moving platform is missing")
		if level_id == 1:
			player.position = Vector2(220.0, 497.0)
			player.velocity = Vector2.ZERO
			await physics_frame
			player.jump_buffer_left = 0.12
			await physics_frame
			assert(player.velocity.y < 0.0, "Jump input did not launch player")
			var previous_x := player.position.x
			for _frame in range(8): await physics_frame
			assert(player.position.x > previous_x, "Automatic running did not advance player")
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
		game.call("_resume")
		assert(not paused, "Resume did not unpause tree")
	var progress_manager: Node = root.get_node("SaveManager")
	var progress_backup := {
		"save_path": progress_manager.save_path,
		"unlocked_level": progress_manager.unlocked_level,
		"completed": progress_manager.completed.duplicate(),
		"best_scores": progress_manager.best_scores.duplicate(true),
		"best_coins": progress_manager.best_coins.duplicate(true),
		"total_coins": progress_manager.total_coins
	}
	progress_manager.save_path = validation_save_path
	progress_manager.unlocked_level = 1
	progress_manager.completed.clear()
	progress_manager.best_scores.clear()
	progress_manager.best_coins.clear()
	progress_manager.total_coins = 0
	game.call("start_level", 1)
	game.set("run_score", 900)
	game.set("run_coins", 3)
	game.call("_complete_level")
	assert(game.get("state") == "level_complete", "Finish flow did not open results screen")
	assert(progress_manager.unlocked_level == 2, "Finishing level 1 did not unlock level 2")
	assert(progress_manager.completed.has(1), "Finishing a level did not record completion")
	assert(int(progress_manager.best_scores.get("1", 0)) >= 900, "Level result did not save score")
	progress_manager.save_path = progress_backup.save_path
	progress_manager.unlocked_level = progress_backup.unlocked_level
	progress_manager.completed = progress_backup.completed
	progress_manager.best_scores = progress_backup.best_scores
	progress_manager.best_coins = progress_backup.best_coins
	progress_manager.total_coins = progress_backup.total_coins
	DirAccess.remove_absolute(ProjectSettings.globalize_path(validation_save_path))
	game.call("_show_main_menu")
	game.queue_free()
	await process_frame
	for _frame in range(130): await process_frame
	print("VALIDATION_OK: project, 5 level builds, player, finish gates, coin scoring, power-ups and pause/resume")
	quit(0)
