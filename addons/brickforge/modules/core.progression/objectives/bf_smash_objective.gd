@tool
class_name BFSmashObjective
extends BFObjectiveRule
## Destroy things. The target is an object name, the file name of a prop, or empty for anything.


func start() -> void:
	BF.api.events.subscribe(&"object_destroyed", _on_destroyed)


func stop() -> void:
	BF.api.events.unsubscribe(&"object_destroyed", _on_destroyed)


func _on_destroyed(event: BFEvent) -> void:
	var object: BFDestructible = event.data[&"object"] as BFDestructible
	if object != null and (data.target.is_empty() or object.object_name == data.target or object.prop.get_file().get_basename() == String(data.target)):
		report.call(1)
