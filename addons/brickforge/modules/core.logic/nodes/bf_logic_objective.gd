@tool
extends BFLogicNode
## Completes an objective, or adds one step to it.

@export var objective: StringName
@export var completes: bool = true


func describe() -> String:
	return String(objective)


func _run(_input: int, data: Dictionary) -> void:
	var level: BFLevel = get_level() as BFLevel
	if level != null and level.objectives != null:
		for entry: BFObjectiveTracker.Entry in level.objectives.entries:
			if entry.data.id == objective:
				level.objectives.advance(entry, entry.data.amount if completes else 1)
	go(0, data)
