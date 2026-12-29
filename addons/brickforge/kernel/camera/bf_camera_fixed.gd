class_name BFCameraFixed
extends BFCameraMode
## Stands still. Optionally turns to look at the players.

@export var transform: Transform3D = Transform3D.IDENTITY
@export var look_at_targets: bool = false


func compute(_current: Transform3D, targets: Array[Node3D], _delta: float) -> Transform3D:
	return look(transform.origin, center_of(targets)) if look_at_targets else transform
