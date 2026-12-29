@tool
class_name BFDialogueLine
extends Resource
## One sentence of a conversation.

@export_multiline var text: String = ""
## Empty uses the character that talks.
@export var speaker: String = ""
@export var animation: StringName = &"talk"
## Empty uses the voice of the character.
@export var sound: StringName = &""
@export_file("*.ogg", "*.wav", "*.mp3") var voice: String = ""
## 0 depends on the length of the text.
@export_range(0.0, 20.0, 0.1) var seconds: float = 0.0


static func make(words: String, who: String = "") -> BFDialogueLine:
	var line: BFDialogueLine = BFDialogueLine.new()
	line.text = words
	line.speaker = who
	return line


func get_seconds() -> float:
	return seconds if seconds > 0.0 else clampf(1.2 + text.length() * 0.055, 1.6, 9.0)
