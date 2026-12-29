class_name BFCameraRail
extends BFCameraMode
## Slides along a curve at the point closest to the players and looks at them.

## Points in world space.
@export var curve: Curve3D
@export var speed: float = 5.0


func compute(current: Transform3D, targets: Array[Node3D], delta: float) -> Transform3D:
	if curve == null or curve.point_count < 2:
		return current
	var center: Vector3 = center_of(targets)
	var goal: Vector3 = curve.get_closest_point(center)
	return look(current.origin.lerp(goal, smoothing(speed, delta)), center)
