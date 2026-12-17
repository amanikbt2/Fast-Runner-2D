extends Node

const LEVEL_PATH := "res://resources/levels/levels.json"
const LEVEL_RESOURCE_DIR := "res://resources/levels/world_1"
var levels: Array[Dictionary] = []
var level_resources: Array[LevelData] = []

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
			var level_id := levels.size()
			var resource_path := "%s/level_%02d.tres" % [LEVEL_RESOURCE_DIR, level_id]
			var level_resource := load(resource_path) as LevelData
			if level_resource == null:
				push_error("Unable to load level metadata resource: " + resource_path)
				level_resource = LevelData.new()
				level_resource.level_id = level_id
				level_resource.title = str(entry.get("name", "LEVEL %02d" % level_id))
				level_resource.description = str(entry.get("desc", ""))
			level_resource.apply_definition(entry)
			level_resources.append(level_resource)
	if levels.size() != parsed.size():
		push_error("Level data contains an invalid definition")

func get_level(level_id: int) -> Dictionary:
	if level_id < 1 or level_id > levels.size(): return {}
	return levels[level_id - 1]

func get_level_resource(level_id: int) -> LevelData:
	if level_id < 1 or level_id > level_resources.size():
		return null
	return level_resources[level_id - 1]

func get_level_resources() -> Array[LevelData]:
	return level_resources
