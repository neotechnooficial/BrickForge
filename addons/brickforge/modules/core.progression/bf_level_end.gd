@tool
class_name BFLevelEnd
extends BFLevelObject
## Finishes the section when a character enters it.

@export var radius: float = 1.6
## Required objectives must be done first.
@export var needs_objectives: bool = true


func _ready() -> void:
	add_child(BFShape.cylinder(radius, 0.1, Color(0.3, 0.9, 0.5), true))


func _physics_process(_delta: float) -> void:
	var running: BFLevel = level as BFLevel
	if running == null or running.is_finished or not is_enabled or not is_visible_in_tree():
		return
	if needs_objectives and running.objectives != null and not running.objectives.is_complete():
		return
	var character: BFCharacter = level.get_nearest_character(global_position, radius)
	if character != null and character.get_player() != null:
		running.complete()


func describe_for_solver(info: BFSolveInfo) -> void:
	info.required = BFTagRequirement.new()
	info.reach = radius
	info.is_goal = true
