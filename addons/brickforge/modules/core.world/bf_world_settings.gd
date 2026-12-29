@tool
class_name BFWorldSettings
extends Resource
## How players move between levels. Stored in the game settings for the module "core.world".

## World where a new game starts. Empty uses the level menu.
@export var start_world: StringName = &""


static func get_current() -> BFWorldSettings:
	var stored: BFWorldSettings = BF.api.config.module_settings.get(&"core.world") as BFWorldSettings
	return stored if stored != null else BFWorldSettings.new()
