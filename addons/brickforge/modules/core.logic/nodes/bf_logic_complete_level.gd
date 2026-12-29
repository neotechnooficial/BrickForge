@tool
extends BFLogicNode
## Finishes the section.


func get_outputs() -> PackedStringArray:
	return PackedStringArray()


func _run(_input: int, _data: Dictionary) -> void:
	var level: BFLevel = get_level() as BFLevel
	if level != null:
		level.complete()
