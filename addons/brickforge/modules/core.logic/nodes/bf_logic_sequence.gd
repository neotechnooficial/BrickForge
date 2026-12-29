@tool
extends BFLogicNode
## Runs its outputs from top to bottom.


func get_outputs() -> PackedStringArray:
	return PackedStringArray(["1", "2", "3", "4"])


func _run(_input: int, data: Dictionary) -> void:
	for output: int in 4:
		go(output, data)
