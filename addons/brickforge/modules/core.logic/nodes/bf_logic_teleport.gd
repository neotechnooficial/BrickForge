@tool
extends BFLogicNode
## Brings the party to an object.

@export var object: StringName


func describe() -> String:
	return "to %s" % object


func _run(_input: int, data: Dictionary) -> void:
	var target: BFLevelObject = find_object(object)
	if target != null:
		var index: int = 0
		for member: BFCharacter in get_level().get_party():
			member.stop_using()
			member.velocity = Vector3.ZERO
			member.global_position = target.global_position + Vector3(0.9 * (index % 3) - 0.9, 0.1, 0.9 * floorf(index / 3.0))
			member.safe_position = member.global_position
			index += 1
	go(0, data)
