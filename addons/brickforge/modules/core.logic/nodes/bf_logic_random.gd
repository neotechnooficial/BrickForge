@tool
extends BFLogicNode
## Chooses one of its outputs by chance.

@export_range(2, 6) var choices: int = 2


func get_outputs() -> PackedStringArray:
	var result: PackedStringArray = PackedStringArray()
	for index: int in choices:
		result.append(str(index + 1))
	return result


func _run(_input: int, data: Dictionary) -> void:
	go(randi() % choices, data)
