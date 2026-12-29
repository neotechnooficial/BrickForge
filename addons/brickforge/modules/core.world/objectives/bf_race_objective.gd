@tool
class_name BFRaceObjective
extends BFObjectiveRule
## Win the race named in the target.


func start() -> void:
	BF.api.events.subscribe(&"race_won", _on_won)


func stop() -> void:
	BF.api.events.unsubscribe(&"race_won", _on_won)


func _on_won(event: BFEvent) -> void:
	if data.target.is_empty() or event.data[&"name"] == data.target:
		report.call(1)
