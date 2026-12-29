@tool
class_name BFGameConfig
extends Resource
## Project-wide game settings. Stored at [constant DEFAULT_PATH].

const DEFAULT_PATH: String = "res://game/game_config.tres"

@export var game_name: String = "Untitled Brick Game"
@export_range(1, 4) var max_players: int = 2
@export_range(1, 20) var save_slot_count: int = 3

## Folder with the characters, levels and other content of this game.
@export_dir var content_root: String = "res://game"

## Folders or zip files with extra LDraw parts, models and meshes for the Prop Creator.
@export var part_sources: PackedStringArray = PackedStringArray()

@export_group("Screens")
## Theme of the HUD and all menus. Empty uses the first theme of the project.
@export var hud_theme: StringName = &""
## Look of the character screen of Free Play, a [BFCharacterScreenLook]. Empty uses the default one.
@export var character_screen: Resource
## People who made this game, for the credits screen.
@export_multiline var credits: String = ""

@export_group("Rules")
## "Classic" lets players come back at once. "Lives" restarts the level when all lives are lost.
## "Downed" leaves them on the ground until a friend holds special to help. Nobody helps in time: like classic.
@export_enum("classic", "lives", "downed") var death_mode: String = "classic"
@export_range(1, 20) var lives: int = 3
## Part of the studs that is lost. They can be picked up again for some seconds.
@export_range(0.0, 1.0, 0.05) var stud_penalty: float = 0.1
@export var max_stud_penalty: int = 5000
@export_range(0.0, 10.0, 0.1) var respawn_seconds: float = 1.2
## Only for downed: seconds until it is too late. 0 is never: no countdown, and a player can hold special to give up.
@export_range(0.0, 120.0, 1.0) var downed_seconds: float = 20.0
## Only for downed: how long a friend holds special.
@export_range(0.2, 10.0, 0.1) var revive_seconds: float = 2.0
## Only for downed: two friends are twice as fast. Off: the number of friends makes no difference.
@export var helpers_add_up: bool = true
## Only for downed: how fast the progress is lost when nobody holds special, compared with how fast it grows.
## 2 is twice as fast. 0 keeps it.
@export_range(0.0, 10.0, 0.1) var revive_drain: float = 0.5
## Only for downed: health after getting up. 0.5 is half.
@export_range(0.1, 1.0, 0.05) var revive_health: float = 0.5
## Hearts, or numbers such as "150 / 200". Numbers convert every half heart of your content into points.
@export_enum("hearts", "numbers") var health_style: String = "hearts"
## Only for numbers. A character with 4 hearts has 200 points when half a heart is 25.
@export_range(1, 10000) var points_per_half_heart: int = 25
## Without half hearts every hit takes at least one whole heart.
@export var half_hearts: bool = true
@export_enum("easy", "normal", "hard") var difficulty: String = "normal"

@export_group("Playing together")
## Dynamic: one picture while players are close, two pictures with a moving border when they separate.
## Off: one camera; players cannot walk out of the picture.
@export_enum("dynamic", "vertical", "horizontal", "off") var split_screen: String = "dynamic"
@export var shared_studs: bool = true
## How party characters behave without a player: "core.helper", "core.peaceful", "core.fierce" or one of a module.
## A character can have its own.
@export var partner_behavior: StringName = &"core.helper"

@export_group("Controls")
## Action -> key or gamepad button. Only changed ones are listed. Players can change them again in the options.
@export var default_keys: Dictionary[StringName, int] = {}
@export var default_buttons: Dictionary[StringName, int] = {}

@export_group("Modules")
## Modules in res://modules run only when listed here. Only enable modules you trust.
@export var enabled_modules: Array[StringName] = []
## Built-in modules run unless listed here.
@export var disabled_modules: Array[StringName] = []
## Module id -> settings resource of the type the module ships.
@export var module_settings: Dictionary[StringName, Resource] = {}


func is_module_enabled(manifest: BFModuleManifest) -> bool:
	if manifest.built_in:
		return manifest.id not in disabled_modules
	return manifest.id in enabled_modules


## Enemies hurt more or less.
func get_damage_factor() -> float:
	return {"easy": 0.5, "hard": 2.0}.get(difficulty, 1.0)


static func load_or_default(path: String = DEFAULT_PATH) -> BFGameConfig:
	if ResourceLoader.exists(path):
		var loaded: BFGameConfig = load(path) as BFGameConfig
		if loaded != null:
			return loaded
		BFLog.error(&"config", "'%s' is not a BFGameConfig. Using defaults." % path)
	return BFGameConfig.new()
