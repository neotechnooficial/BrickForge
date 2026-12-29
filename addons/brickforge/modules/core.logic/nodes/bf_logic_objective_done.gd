@tool
extends BFLogicNode
## Starts when an objective is completed.

@export var objective: StringName


func get_inputs() -> PackedStringArray:
	return PackedStringArray()


func describe() -> String:
	return String(objective)


func _start() -> void:
	listen(&"objective_completed", func(event: BFEvent) -> void:
		if event.data[&"id"] == objective:
			runner.start_from(id, 0, event.data))
