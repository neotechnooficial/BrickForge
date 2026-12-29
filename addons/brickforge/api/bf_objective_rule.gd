@tool
class_name BFObjectiveRule
extends RefCounted
## Decides when an objective makes progress. Register scripts in the "objectives" category.

var level: BFLevel
var data: BFObjectiveData
## Call with the amount of progress.
var report: Callable


func setup(in_level: BFLevel, objective: BFObjectiveData) -> void:
	level = in_level
	data = objective


func start() -> void:
	pass


func tick(_delta: float) -> void:
	pass


func stop() -> void:
	pass


## Only for challenges that are decided when the level ends.
func is_met_at_end() -> bool:
	return false
