@tool
extends BFLogicNode
## Shows a text on the screen.

@export_multiline var text: String = "Hello!"
@export_range(0.5, 30.0) var seconds: float = 3.0


func describe() -> String:
	return text.left(28)


func _run(_input: int, data: Dictionary) -> void:
	BFHud.show_message(runner.tr(text), seconds)
	go(0, data)
