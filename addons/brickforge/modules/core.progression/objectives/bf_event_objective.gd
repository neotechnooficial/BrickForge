@tool
class_name BFEventObjective
extends BFObjectiveRule
## Waits for a logic event of the target object. The target "a*" counts all objects whose name starts with "a".


func start() -> void:
	var wanted: String = String(data.target)
	for id: StringName in level.get_objects():
		if String(id) == wanted or (wanted.ends_with("*") and String(id).begins_with(wanted.trim_suffix("*"))):
			level.find_object(id).triggered.connect(_on_triggered)


func _on_triggered(event: StringName, _data: Dictionary) -> void:
	if event == data.event:
		report.call(1)
