@tool
extends BFLogicNode
## Tells an object to do something: open, close, show, hide, enable, disable, remove, destroy ...

@export var object: StringName
@export var action: StringName = &"open"
## Extra value for some actions, such as the name of a moving group.
@export var argument: String


func describe() -> String:
	return "%s: %s %s" % [object, action, argument]


func _run(_input: int, data: Dictionary) -> void:
	var target: BFLevelObject = find_object(object)
	if target != null:
		target.run_action(action, argument)
	go(0, data)
