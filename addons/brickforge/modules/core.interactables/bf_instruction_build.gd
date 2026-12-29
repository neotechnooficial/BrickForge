@tool
class_name BFInstructionBuild
extends BFBuildPile
## Build from instructions: choose the right parts before the time is over.

@export_range(1, 3) var difficulty: int = 1


func _on_begin(character: BFCharacter) -> void:
	if not is_built:
		BFMiniGameHost.get_default().start(&"core.pick_part", character, {&"difficulty": difficulty}, _on_done.bind(character))


func _on_hold(_character: BFCharacter, _delta: float) -> void:
	pass


func _on_done(success: bool, character: BFCharacter) -> void:
	if success:
		finish(character)
