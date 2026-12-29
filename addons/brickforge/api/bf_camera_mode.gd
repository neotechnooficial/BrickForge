@tool
class_name BFCameraMode
extends Resource
## Base class for camera behavior. Extend it to make a new camera.


## Returns where the camera should be this frame. [param targets] is never empty.
func compute(current: Transform3D, _targets: Array[Node3D], _delta: float) -> Transform3D:
	return current


## Last correction before the view is shown, for example to stay in front of walls. [param pose] itself is not changed.
func adjust(pose: Transform3D, _targets: Array[Node3D], _delta: float) -> Transform3D:
	return pose


static func center_of(targets: Array[Node3D]) -> Vector3:
	var sum: Vector3 = Vector3.ZERO
	for target: Node3D in targets:
		sum += target.global_position
	return sum / targets.size()


## Like looking_at, but safe when both points are equal or the view is vertical.
static func look(from: Vector3, to: Vector3) -> Transform3D:
	var direction: Vector3 = to - from
	if direction.is_zero_approx():
		return Transform3D(Basis.IDENTITY, from)
	var up: Vector3 = Vector3.FORWARD if absf(direction.normalized().y) > 0.999 else Vector3.UP
	return Transform3D(Basis.looking_at(direction, up), from)


## Frame-rate independent smoothing weight.
static func smoothing(speed: float, delta: float) -> float:
	return 1.0 - exp(-speed * delta)
