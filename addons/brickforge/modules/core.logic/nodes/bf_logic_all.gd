@tool
extends BFLogicNode
## Continues when every input was reached, for example when both pads are pressed.

@export_range(2, 6) var needed: int = 2
## Start again afterwards.
@export var repeats: bool = false

var _seen: Dictionary[int, bool] = {}
var _is_done: bool = false


func get_inputs() -> PackedStringArray:
	var result: PackedStringArray = PackedStringArray()
	for index: int in needed:
		result.append(str(index + 1))
	result.append("Reset")
	return result


func _run(input: int, data: Dictionary) -> void:
	if input >= needed:
		_seen.clear()
		_is_done = false
		return
	_seen[input] = true
	if _seen.size() >= needed and not _is_done:
		_is_done = not repeats
		_seen.clear()
		go(0, data)
