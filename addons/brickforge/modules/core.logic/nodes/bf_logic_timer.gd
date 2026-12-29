@tool
extends BFLogicNode
## Starts after some time, once or again and again.

@export_range(0.1, 3600.0) var seconds: float = 5.0
@export var repeats: bool = true

var _left: float = -1.0


func get_inputs() -> PackedStringArray:
	return PackedStringArray()


func describe() -> String:
	return ("every %s s" if repeats else "after %s s") % String.num(seconds, 1)


func _start() -> void:
	_left = seconds


func _tick(delta: float) -> void:
	if _left < 0.0:
		return
	_left -= delta
	if _left < 0.0:
		if repeats:
			_left += seconds
		runner.start_from(id, 0)
