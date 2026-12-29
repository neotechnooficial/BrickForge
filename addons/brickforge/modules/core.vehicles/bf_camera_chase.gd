@tool
class_name BFCameraChase
extends BFCameraFollow
## Stays behind a vehicle and looks ahead.

var vehicle: BFVehicle


func compute(current: Transform3D, targets: Array[Node3D], delta: float) -> Transform3D:
	if not is_instance_valid(vehicle) or vehicle.def == null:
		return super(current, targets, delta)
	var def: BFVehicleDef = vehicle.def
	var center: Vector3 = vehicle.body.global_position
	var pace: float = clampf(absf(vehicle.speed) / def.max_speed, 0.0, 1.5)
	# Turn around the vehicle smoothly instead of cutting through it.
	var behind: Vector3 = current.origin - center
	behind.y = 0.0
	if behind.length_squared() < 0.01:
		behind = -vehicle.heading
	var turn: float = behind.normalized().signed_angle_to(-vehicle.heading, Vector3.UP)
	behind = behind.normalized().rotated(Vector3.UP, turn * smoothing(1.0 + pace * 2.2, delta))
	var goal: Vector3 = center + behind * def.camera_distance * (1.0 + pace * 0.12) + Vector3.UP * def.camera_height
	var origin: Vector3 = Vector3(goal.x, lerpf(current.origin.y, goal.y, smoothing(speed, delta)), goal.z)
	var look_at: Vector3 = center + vehicle.heading * 2.0 + Vector3.UP * def.get_bounds().size.y * 0.7
	var wanted: Basis = look(origin, look_at).basis
	return Transform3D(current.basis.orthonormalized().slerp(wanted, smoothing(10.0, delta)), origin)
