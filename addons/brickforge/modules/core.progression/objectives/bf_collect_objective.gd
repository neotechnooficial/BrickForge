@tool
class_name BFCollectObjective
extends BFObjectiveRule
## Collect a number of collectibles of the type given as target.


func start() -> void:
	BF.api.events.subscribe(&"collectible_found", _on_found)


func stop() -> void:
	BF.api.events.unsubscribe(&"collectible_found", _on_found)


func _on_found(event: BFEvent) -> void:
	if event.data[&"type"] == data.target:
		report.call(1)
