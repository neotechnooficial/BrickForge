@tool
class_name BFCheckpoint
extends BFLevelObject
## Saves the progress of the game and becomes the place to return to.

@export var radius: float = 2.0

var _is_used: bool = false


func _physics_process(_delta: float) -> void:
	if _is_used or level == null:
		return
	var character: BFCharacter = level.get_nearest_character(global_position, radius)
	if character == null or character.get_player() == null:
		return
	_is_used = true
	for member: BFCharacter in level.get_party():
		member.safe_position = global_position
	BFVfx.get_default().ring(global_position, Color(0.4, 0.9, 1.0), radius)
	BF.api.events.emit(&"checkpoint_reached", {&"checkpoint": self})
	send(&"reached", {&"character": character})


func get_logic_events() -> Array[StringName]:
	return [&"reached"]


func describe_for_solver(info: BFSolveInfo) -> void:
	info.required = BFTagRequirement.new()
	info.reach = radius
	info.events = [&"reached"]
