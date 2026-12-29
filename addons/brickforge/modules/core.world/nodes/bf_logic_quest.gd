@tool
extends BFLogicNode
## Starts a quest, or asks how far it is.

@export var quest: StringName
@export_enum("start", "finish", "check") var what: String = "start"


func get_outputs() -> PackedStringArray:
	return PackedStringArray(["Then", "Done already", "Running"])


func describe() -> String:
	return "%s %s" % [what, quest]


func _run(_input: int, data: Dictionary) -> void:
	var quests: BFQuests = BFQuests.get_default()
	match what:
		"start":
			quests.start(quest)
			go(0, data)
		"finish":
			quests.finish(quest)
			go(0, data)
		_:
			var state: String = quests.get_state(quest)
			go(1 if state == "done" else (2 if not state.is_empty() else 0), data)
