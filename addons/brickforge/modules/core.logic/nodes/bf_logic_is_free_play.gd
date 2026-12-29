@tool
extends BFLogicNode
## Story Mode or Free Play?


func get_outputs() -> PackedStringArray:
	return PackedStringArray(["Free Play", "Story"])


func _run(_input: int, data: Dictionary) -> void:
	go(0 if get_level().is_free_play else 1, data)
