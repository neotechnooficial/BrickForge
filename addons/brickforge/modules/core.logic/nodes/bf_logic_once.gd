@tool
extends BFLogicNode
## Lets only the first signal through.

var _is_done: bool = false


func get_inputs() -> PackedStringArray:
	return PackedStringArray(["In", "Reset"])


func _run(input: int, data: Dictionary) -> void:
	if input == 1:
		_is_done = false
	elif not _is_done:
		_is_done = true
		go(0, data)
