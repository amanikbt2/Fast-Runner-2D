extends Resource
class_name LevelData

@export_range(1, 99, 1) var level_id: int = 1
@export_range(1, 5, 1) var world_id: int = 1
@export_range(1, 999, 1) var global_level_id: int = 1
@export var title: String = ""
@export_multiline var description: String = ""
@export_enum("Easy", "Normal", "Hard", "Expert") var difficulty: String = "Easy"

# Geometry and gameplay settings are loaded from levels.json by LevelManager,
# keeping one shared definition for both gameplay construction and UI previews.
var definition: Dictionary = {}

func apply_definition(level_definition: Dictionary) -> void:
	definition = level_definition
	if title.is_empty():
		title = str(definition.get("name", "LEVEL %02d" % level_id))
	if description.is_empty():
		description = str(definition.get("desc", ""))
