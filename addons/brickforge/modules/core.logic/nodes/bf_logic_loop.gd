@tool
extends BFLogicNode
## Repeats an output several times.

@export_range(1, 1000) var times: int = 3
@export_range(0.0, 60.0) var pause_seconds: float = 0.5

var _left: int = 0
var _wait: float = 0.0
var _data: Dictionary = {}


func get_outputs() -> PackedStringArray:
	return PackedStringArray(["Each time", "Done"])


func describe() -> String:
	return "%d×" % times


func _run(_input: int, data: Dictionary) -> void:
	_left = times
	_wait = 0.0
	_data = data


func _tick(delta: float) -> void:
	if _left <= 0:
		return
	_wait -= delta
	while _wait <= 0.0 and _left > 0:
		_left -= 1
		_wait += maxf(pause_seconds, 0.001)
		go(0, _data)
	if _left == 0:
		go(1, _data)
