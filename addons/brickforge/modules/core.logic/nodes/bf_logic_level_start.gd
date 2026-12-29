@tool
extends BFLogicNode
## Starts when the level begins.

var _is_done: bool = false


func get_inputs() -> PackedStringArray:
	return PackedStringArray()


# The first tick, so every object is ready.
func _tick(_delta: float) -> void:
	if not _is_done:
		_is_done = true
		runner.start_from(id, 0)
