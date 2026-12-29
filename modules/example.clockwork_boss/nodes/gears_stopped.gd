@tool
extends BFLogicNode
## Starts when a gear of the clockwork boss stops.


func get_inputs() -> PackedStringArray:
	return PackedStringArray()


func get_outputs() -> PackedStringArray:
	return PackedStringArray(["Every gear", "All stopped"])


func _start() -> void:
	listen(&"example.clockwork_boss.gear_stopped", func(event: BFEvent) -> void:
		var data: Dictionary = {&"count": event.data[&"left"]}
		runner.start_from(id, 0, data)
		if int(event.data[&"left"]) == 0:
			runner.start_from(id, 1, data))
