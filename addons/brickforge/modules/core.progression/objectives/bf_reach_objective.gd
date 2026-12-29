@tool
class_name BFReachObjective
extends BFObjectiveRule
## A character must reach the target object.


func tick(_delta: float) -> void:
	var target: BFLevelObject = level.find_object(data.target)
	if target != null and level.get_nearest_character(target.global_position, 2.0) != null:
		report.call(data.amount)
