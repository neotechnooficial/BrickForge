@tool
extends BFLogicNode
## Starts when an object reports something, such as a pad that is pressed.

@export var object: StringName
## Event of the object, such as "activated", "destroyed", "entered" or "collected".
@export var event: StringName = &"activated"
## Only characters with this ability count. Empty means everyone.
@export var tag: StringName


func get_inputs() -> PackedStringArray:
	return PackedStringArray()


func describe() -> String:
	return "%s: %s%s" % [object, event, " by %s" % tag if not tag.is_empty() else ""]


func _start() -> void:
	var target: BFLevelObject = find_object(object)
	if target == null:
		BFLog.warn(&"logic", "Object '%s' does not exist." % object)
		return
	target.triggered.connect(func(name: StringName, data: Dictionary) -> void:
		if name != event:
			return
		if not tag.is_empty():
			var character: BFCharacter = data.get(&"character") as BFCharacter
			if character == null or not character.has_tag(tag):
				return
		runner.start_from(id, 0, data))
