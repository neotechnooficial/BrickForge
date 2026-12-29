@tool
extends BFLogicNode
## Shakes the camera.

@export_range(0.0, 2.0) var strength: float = 0.5


func _run(_input: int, data: Dictionary) -> void:
	BF.api.camera.shake(strength)
	go(0, data)
