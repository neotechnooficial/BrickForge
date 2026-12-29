@tool
class_name BFSurviveObjective
extends BFObjectiveRule
## Hold out for the given number of seconds.

var _time: float = 0.0


func tick(delta: float) -> void:
	_time += delta
	if _time >= 1.0:
		_time -= 1.0
		report.call(1)
