@tool
extends BFLogicNode
## A party member or an object of the level says something.

@export_multiline var text: String = "Look at that!"
## Name shown before the text. Empty uses the character that caused the event.
@export var speaker: String = ""


func get_outputs() -> PackedStringArray:
	return PackedStringArray(["Then", "Afterwards"])


func describe() -> String:
	return text.left(28)


func _run(_input: int, data: Dictionary) -> void:
	var character: BFCharacter = get_character(data) if speaker.is_empty() else null
	BFDialoguePlayer.get_default().say([BFDialogueLine.make(text, speaker)] as Array[BFDialogueLine], character, func() -> void: go(1, data))
	go(0, data)
