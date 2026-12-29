@tool
extends BFLogicNode
## Sends "logic_signal" to modules and other graphs. Listen to it with a Game Event node.

@export var name: String = "my_signal"


func describe() -> String:
	return name


func _run(_input: int, data: Dictionary) -> void:
	BF.api.events.emit(&"logic_signal", {&"name": name, &"character": get_character(data)})
	go(0, data)
