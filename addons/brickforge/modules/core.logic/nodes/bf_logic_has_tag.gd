@tool
extends BFLogicNode
## Checks whether a character, or anyone in the party, has an ability.

@export var tag: StringName = &"grapple"
@export var whole_party: bool = false


func get_outputs() -> PackedStringArray:
	return PackedStringArray(["Yes", "No"])


func describe() -> String:
	return "%s has %s" % ["the party" if whole_party else "character", tag]


func _run(_input: int, data: Dictionary) -> void:
	var found: bool = false
	if whole_party:
		found = get_level().get_party().any(func(member: BFCharacter) -> bool: return member.has_tag(tag))
	else:
		var character: BFCharacter = get_character(data)
		found = character != null and character.has_tag(tag)
	go(0 if found else 1, data)
