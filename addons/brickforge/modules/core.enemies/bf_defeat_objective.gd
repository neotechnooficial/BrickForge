@tool
class_name BFDefeatObjective
extends BFObjectiveRule
## Defeat a number of enemies. The target is an enemy id, or empty for any enemy.


func start() -> void:
	BF.api.events.subscribe(&"enemy_defeated", _on_defeated)


func stop() -> void:
	BF.api.events.unsubscribe(&"enemy_defeated", _on_defeated)


func _on_defeated(event: BFEvent) -> void:
	if data.target.is_empty() or event.data[&"id"] == data.target:
		report.call(1)
