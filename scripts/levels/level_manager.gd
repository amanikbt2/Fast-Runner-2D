extends Node

const LEVEL_PATH := "res://resources/levels/levels.json"
const WORLD_COUNT := 5
const LEVELS_PER_WORLD := 5
var levels: Array[Dictionary] = []
var level_resources: Array[LevelData] = []
var worlds: Array[Dictionary] = [
	{},
	{"name": "Volcanic Lands", "theme": "volcano"},
	{"name": "Desert Dash", "theme": "desert"},
	{"name": "Ice Realm", "theme": "ice"},
	{"name": "Jungle Ruins", "theme": "jungle"},
	{"name": "Space Run", "theme": "space"}
]

func _ready() -> void:
	for world_id in range(1, WORLD_COUNT + 1):
		var path := LEVEL_PATH if world_id == 1 else "res://resources/levels/world_%d/levels.json" % world_id
		var file := FileAccess.open(path, FileAccess.READ)
		if file == null:
			push_error("Unable to open level data: " + path)
			continue
		var parsed: Variant = JSON.parse_string(file.get_as_text())
		if not parsed is Array or parsed.size() != LEVELS_PER_WORLD:
			push_error("Expected exactly %d levels in %s" % [LEVELS_PER_WORLD, path])
			continue
		for index in range(parsed.size()):
			var entry: Variant = parsed[index]
			if not entry is Dictionary or not entry.has("name") or not entry.has("platforms"):
				push_error("Invalid level definition in %s at stage %d" % [path, index + 1])
				continue
			_register_level(entry, world_id, index + 1)

func _register_level(source: Dictionary, world_id: int, local_level: int) -> void:
	var entry := source.duplicate(true)
	var global_id := levels.size() + 1
	entry["world_id"] = world_id
	entry["world_level"] = local_level
	entry["global_level_id"] = global_id
	entry["world_name"] = str(worlds[world_id].name)
	entry["theme"] = str(worlds[world_id].theme)
	levels.append(entry)
	var resource_path := "res://resources/levels/world_%d/level_%02d.tres" % [world_id, local_level]
	var level_resource: LevelData = load(resource_path) as LevelData if ResourceLoader.exists(resource_path) else null
	if level_resource == null:
		level_resource = LevelData.new()
		level_resource.title = str(entry.get("name", "LEVEL %02d" % local_level))
		level_resource.description = str(entry.get("desc", ""))
		level_resource.difficulty = str(entry.get("difficulty", "Normal"))
	level_resource.level_id = local_level
	level_resource.world_id = world_id
	level_resource.global_level_id = global_id
	level_resource.apply_definition(entry)
	level_resources.append(level_resource)

func get_level(level_id: int) -> Dictionary:
	if level_id < 1 or level_id > levels.size(): return {}
	return levels[level_id - 1]

func get_level_resource(level_id: int) -> LevelData:
	if level_id < 1 or level_id > level_resources.size():
		return null
	return level_resources[level_id - 1]

func get_level_resources() -> Array[LevelData]:
	return level_resources

func get_world_level_resources(world_id: int) -> Array[LevelData]:
	var result: Array[LevelData] = []
	for level_resource in level_resources:
		if level_resource.world_id == world_id:
			result.append(level_resource)
	return result

func get_world_start_level(world_id: int) -> int:
	if world_id < 1 or world_id > WORLD_COUNT:
		return 0
	return (world_id - 1) * LEVELS_PER_WORLD + 1

func get_world_name(world_id: int) -> String:
	if world_id < 1 or world_id > WORLD_COUNT:
		return "Unknown World"
	return str(worlds[world_id].name)
