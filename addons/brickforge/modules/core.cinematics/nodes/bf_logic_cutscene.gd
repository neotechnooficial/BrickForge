@tool
extends BFLogicNode
## Plays a cutscene and continues when it is over or skipped.

@export var cutscene: StringName


func get_outputs() -> PackedStringArray:
	return PackedStringArray(["Afterwards"])


func describe() -> String:
	return String(cutscene)


func _run(_input: int, data: Dictionary) -> void:
	var player: BFCutscenePlayer = BFCutscenePlayer.get_default()
	if player.play(cutscene, get_level()):
		player.finished.connect(func() -> void: go(0, data), CONNECT_ONE_SHOT)
	else:
		go(0, data)
