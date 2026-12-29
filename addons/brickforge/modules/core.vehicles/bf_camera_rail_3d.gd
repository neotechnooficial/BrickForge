@tool
class_name BFCameraRail3D
extends BFCameraMode
## Follows vehicles on a [BFVehicleRail]. It moves with the rail and only a little with the steering.

var rail: BFVehicleRail


func compute(current: Transform3D, _targets: Array[Node3D], delta: float) -> Transform3D:
	var vehicle: BFVehicle = rail.get_leader() if is_instance_valid(rail) else null
	if vehicle == null:
		return current
	var state: Array = rail.riding[vehicle]
	var frame: Transform3D = rail.sample(state[0] as float)
	var offset: Vector2 = state[1]
	var goal: Transform3D = frame * Transform3D(Basis.IDENTITY, rail.camera_offset + Vector3(offset.x * 0.6, offset.y * 0.6, 0.0))
	var view: Transform3D = look(goal.origin, frame * Vector3(offset.x * 0.75, offset.y * 0.75, -12.0))
	var weight: float = smoothing(12.0, delta)
	# The path moves fast, so follow its movement exactly and smooth only the rest.
	var origin: Vector3 = current.origin + (-frame.basis.z) * vehicle.speed * delta
	return Transform3D(current.basis.orthonormalized().slerp(view.basis, smoothing(6.0, delta)), origin.lerp(view.origin, weight))
