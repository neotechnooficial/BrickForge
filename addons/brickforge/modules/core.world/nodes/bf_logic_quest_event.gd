@tool
extends BFLogicNode
## Continues when a quest starts, ends well or fails.

@export var quest: StringName


func get_inputs() -> PackedStringArray:
	return PackedStringArray()


func get_outputs() -> PackedStringArray:
	return PackedStringArray(["Started", "Finished", "Failed"])


func describe() -> String:
	return String(quest)


func _start() -> void:
	var events: Array[StringName] = [&"quest_started", &"quest_finished", &"quest_failed"]
	for index: int in events.size():
		listen(events[index], func(event: BFEvent) -> void:
			if event.data[&"id"] == quest:
				runner.start_from(id, index))
