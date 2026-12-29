@tool
class_name BFLogicNode
extends RefCounted
## Base class of Logic Graph nodes. Exported properties appear in the graph.
## Call [method go] to continue with the nodes connected to an output.

var runner: BFLogicRunner
var id: int = 0


func get_inputs() -> PackedStringArray:
	return PackedStringArray(["In"])


func get_outputs() -> PackedStringArray:
	return PackedStringArray(["Then"])


## Short text shown in the node.
func describe() -> String:
	return ""


## Runs once when the level starts. Events subscribe here.
func _start() -> void:
	pass


## Something arrived at an input. [param data] can hold "character" and values of the event.
func _run(_input: int, data: Dictionary) -> void:
	go(0, data)


func _tick(_delta: float) -> void:
	pass


## Runs when the level is closed.
func _stop() -> void:
	pass


func go(output: int, data: Dictionary = {}) -> void:
	runner.follow(id, output, data)


func get_level() -> BFLevelBase:
	return runner.level


## Object by the name it has in the Level Editor.
func find_object(name: StringName) -> BFLevelObject:
	return runner.level.find_object(name) if runner.level != null else null


## The character that caused the event, or the one player one controls.
func get_character(data: Dictionary) -> BFCharacter:
	var character: Variant = data.get(&"character")
	if is_instance_valid(character) and character is BFCharacter:
		return character
	for player: BFPlayer in BF.api.players.get_players():
		if is_instance_valid(player.active_character):
			return player.active_character as BFCharacter
	return null


## Listens to an event of the event bus until the level is closed.
func listen(event: StringName, action: Callable) -> void:
	runner.listen(event, action)
