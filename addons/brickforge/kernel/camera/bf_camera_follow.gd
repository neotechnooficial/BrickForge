class_name BFCameraFollow
extends BFCameraMode
## Classic camera: keeps an offset to the group and moves back when players separate.

@export var offset: Vector3 = Vector3(0.0, 5.0, 8.0)
@export var speed: float = 6.0
## Extra distance per meter between the center and the farthest target.
@export var zoom_per_meter: float = 0.12
@export var max_zoom: float = 2.0
## Moves in front of walls that would hide the characters.
@export var avoids_walls: bool = true

var _pull: float = 1.0


func compute(current: Transform3D, targets: Array[Node3D], delta: float) -> Transform3D:
	var center: Vector3 = center_of(targets)
	var spread: float = 0.0
	for target: Node3D in targets:
		spread = maxf(spread, center.distance_to(target.global_position))
	var zoom: float = minf(1.0 + spread * zoom_per_meter, max_zoom)
	var goal: Vector3 = center + offset * zoom
	var origin: Vector3 = current.origin.lerp(goal, smoothing(speed, delta))
	# Constant angle: the view does not swing while the camera catches up.
	return Transform3D(look(goal, center + Vector3.UP * 0.9).basis, origin)


func adjust(pose: Transform3D, targets: Array[Node3D], delta: float) -> Transform3D:
	if not avoids_walls:
		return pose
	var center: Vector3 = center_of(targets) + Vector3.UP * 1.4
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(center, pose.origin, BF.LAYER_WORLD)
	var hit: Dictionary = targets[0].get_world_3d().direct_space_state.intersect_ray(query)
	var wanted: float = 1.0
	if not hit.is_empty():
		var length: float = center.distance_to(pose.origin)
		wanted = clampf((center.distance_to(hit["position"] as Vector3) - 0.5) / length, 0.2, 1.0)
	_pull = lerpf(_pull, wanted, smoothing(14.0 if wanted < _pull else 2.5, delta))
	return Transform3D(pose.basis, center.lerp(pose.origin, _pull)) if _pull < 0.999 else pose
