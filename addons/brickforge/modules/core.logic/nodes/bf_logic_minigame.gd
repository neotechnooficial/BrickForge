@tool
extends BFLogicNode
## Starts a mini-game for the character that caused the event.

@export_enum("core.maze", "core.pipes", "core.symbols", "core.rhythm", "core.quick_time", "core.pick_part") var minigame: String = "core.quick_time"
@export_range(1, 3) var difficulty: int = 1


func get_outputs() -> PackedStringArray:
	return PackedStringArray(["Won", "Lost"])


func describe() -> String:
	return minigame


func _run(_input: int, data: Dictionary) -> void:
	var character: BFCharacter = get_character(data)
	if character == null:
		go(1, data)
		return
	BFMiniGameHost.get_default().start(StringName(minigame), character, {&"difficulty": difficulty}, func(success: bool) -> void: go(0 if success else 1, data))
