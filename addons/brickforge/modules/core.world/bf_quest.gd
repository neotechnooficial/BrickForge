@tool
class_name BFQuest
extends Resource
## A side quest: somebody asks, the players do something, somebody says thanks.

@export var id: StringName
@export var display_name: String = "New Quest"
@export_multiline var description: String = ""
## World where the quest takes place.
@export var world: StringName = &""

@export_group("Conversation")
@export var start_lines: Array[BFDialogueLine] = []
## Said while the quest is not finished.
@export var waiting_lines: Array[BFDialogueLine] = []
@export var thanks_lines: Array[BFDialogueLine] = []

@export_group("Tasks")
@export var objectives: Array[BFObjectiveData] = []
## Objects that exist only during the quest.
@export var shows: Array[StringName] = []
## Players come back to the giver at the end.
@export var returns_to_giver: bool = true
## 0 has no limit.
@export_range(0.0, 1800.0, 1.0) var time_limit: float = 0.0

@export_group("Reward")
@export var studs: int = 2000
@export var gives_gold_brick: bool = true
@export var unlock_characters: Array[StringName] = []
@export var unlock_vehicles: Array[StringName] = []

@export_group("Available")
## Finish this quest first.
@export var after_quest: StringName = &""
## Finish this level first.
@export var after_level: StringName = &""
