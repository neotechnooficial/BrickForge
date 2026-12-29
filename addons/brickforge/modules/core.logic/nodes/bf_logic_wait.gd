@tool
extends BFLogicNode
## Continues after some time.

@export_range(0.05, 600.0) var seconds: float = 1.0

var _waiting: Array[Array] = []


func describe() -> String:
	return "%s s" % String.num(seconds, 2)


func _run(_input: int, data: Dictionary) -> void:
	_waiting.append([seconds, data])


func _tick(delta: float) -> void:
	for entry: Array in _waiting.duplicate():
		entry[0] = float(entry[0]) - delta
		if float(entry[0]) <= 0.0:
			_waiting.erase(entry)
			go(0, entry[1] as Dictionary)
