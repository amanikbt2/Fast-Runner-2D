extends Node

const SAVE_PATH := "user://lava_runner.cfg"
var save_path: String = SAVE_PATH
var unlocked_level: int = 1
var completed: Array[int] = []
var best_scores: Dictionary = {}
var best_coins: Dictionary = {}
var total_coins: int = 0
var music_volume: float = 0.7
var sfx_volume: float = 0.8

func _ready() -> void:
	load_progress()

func load_progress() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(save_path) != OK:
		return
	var level_count: int = maxi(1, get_node("/root/LevelManager").levels.size())
	unlocked_level = clampi(int(cfg.get_value("progress", "unlocked_level", 1)), 1, level_count)
	completed.clear()
	for value in cfg.get_value("progress", "completed", []):
		var level := int(value)
		if level >= 1 and level <= get_node("/root/LevelManager").levels.size() and not completed.has(level): completed.append(level)
	best_scores = cfg.get_value("progress", "best_scores", {})
	best_coins = cfg.get_value("progress", "best_coins", {})
	total_coins = maxi(0, int(cfg.get_value("progress", "total_coins", 0)))
	music_volume = clampf(float(cfg.get_value("settings", "music", 0.7)), 0.0, 1.0)
	sfx_volume = clampf(float(cfg.get_value("settings", "sfx", 0.8)), 0.0, 1.0)

func complete_level(level: int, score: int, coins: int) -> void:
	var first_completion := not completed.has(level)
	if first_completion:
		completed.append(level)
		total_coins += coins
	var key := str(level)
	best_scores[key] = maxi(int(best_scores.get(key, 0)), score)
	best_coins[key] = maxi(int(best_coins.get(key, 0)), coins)
	if level < get_node("/root/LevelManager").levels.size(): unlocked_level = maxi(unlocked_level, level + 1)
	save_progress()

func save_progress() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "unlocked_level", unlocked_level)
	cfg.set_value("progress", "completed", completed)
	cfg.set_value("progress", "best_scores", best_scores)
	cfg.set_value("progress", "best_coins", best_coins)
	cfg.set_value("progress", "total_coins", total_coins)
	cfg.set_value("settings", "music", music_volume)
	cfg.set_value("settings", "sfx", sfx_volume)
	cfg.save(save_path)
