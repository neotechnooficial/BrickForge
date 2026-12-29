@tool
class_name BFLevelDef
extends Resource
## A level in the story: sections, cast and rewards.

@export var id: StringName
@export var display_name: String = "New Level"
@export_multiline var description: String
## Levels of the same episode belong together. The Story page changes it.
@export var episode: String = ""
@export var order: int = 0
## Bonus levels do not belong to the story.
@export var is_bonus: bool = false
@export var picture: Texture2D
## Paths of BFLevelData resources, played in order.
@export var sections: PackedStringArray = PackedStringArray()
## Characters of the first playthrough. The first two are controlled at the start.
@export var story_cast: Array[StringName] = []
@export var has_free_play: bool = true
@export_group("Goals")
@export var stud_target: int = 10000
@export var minikit_total: int = 10
@export var challenges: Array[BFObjectiveData] = []
## Collectible type -> number placed in all sections. The Level Editor counts them.
@export var collectible_totals: Dictionary[StringName, int] = {}
@export_group("Rewards")
@export var unlock_characters: Array[StringName] = []
@export var gold_bricks_for_story: int = 1
@export var gold_bricks_for_studs: int = 1
@export_group("Unlocking")
@export var unlock: BFUnlockRule = BFUnlockRule.new()
@export_group("Cutscenes")
@export var intro: StringName
@export var outro: StringName


func load_section(index: int) -> BFLevelData:
	return load(sections[index]) as BFLevelData if index >= 0 and index < sections.size() else null
