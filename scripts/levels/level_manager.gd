extends Node

const LEVEL_PATH := "res://resources/levels/levels.json"
var levels: Array[Dictionary] = []

func _ready() -> void:
	var file := FileAccess.open(LEVEL_PATH, FileAccess.READ)
	if file == null:
		push_error("Unable to open level data: " + LEVEL_PATH)
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not parsed is Array or parsed.is_empty():
		push_error("Expected one or more valid level definitions")
		return
	for entry in parsed:
		if entry is Dictionary and entry.has("name") and entry.has("platforms"):
			levels.append(entry)
	if levels.size() != parsed.size():
		push_error("Level data contains an invalid definition")

func get_level(level_id: int) -> Dictionary:
	if level_id < 1 or level_id > levels.size(): return {}
	return levels[level_id - 1]
