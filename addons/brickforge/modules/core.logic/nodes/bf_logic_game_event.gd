@tool
extends BFLogicNode
## Starts on any event of the game, such as "enemy_defeated" or "collectible_found".

@export var event: StringName = &"collectible_found"
## Optional: only when this value of the event ...
@export var field: StringName
## ... has this text.
@export var equals: String


func get_inputs() -> PackedStringArray:
	return PackedStringArray()


func describe() -> String:
	return "%s%s" % [event, " (%s = %s)" % [field, equals] if not field.is_empty() else ""]


func _start() -> void:
	listen(event, func(found: BFEvent) -> void:
		if field.is_empty() or str(found.data.get(field)) == equals:
			runner.start_from(id, 0, found.data))
