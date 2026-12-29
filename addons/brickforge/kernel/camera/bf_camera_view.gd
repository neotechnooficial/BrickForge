@tool
class_name BFCameraView
extends RefCounted
## One picture: a camera with its mode and what it looks at.

var player_index: int = -1
var camera: Camera3D
var mode: BFCameraMode
var targets: Array[Node3D] = []
## Part of the window from 0 to 1.
var rect: Rect2 = Rect2(0.0, 0.0, 1.0, 1.0)

## View before walls are avoided, and what was shown last.
var _pose: Transform3D
var _shown: Transform3D


func update(delta: float, shake: float) -> void:
	targets = targets.filter(_is_usable)
	if not is_instance_valid(camera) or not camera.is_inside_tree() or targets.is_empty():
		return
	# Somebody else moved the camera: continue from there.
	if not camera.global_transform.is_equal_approx(_shown):
		_pose = camera.global_transform
	_pose = mode.compute(_pose, targets, delta)
	camera.global_transform = mode.adjust(_pose, targets, delta)
	_shown = camera.global_transform
	camera.h_offset = randf_range(-0.3, 0.3) * shake
	camera.v_offset = randf_range(-0.3, 0.3) * shake


## Continues with the same picture as another view.
func copy_from(other: BFCameraView) -> void:
	_pose = other._pose
	_shown = other._shown
	camera.global_transform = _shown
	camera.fov = other.camera.fov


# Untyped on purpose: a freed object cannot be passed to a typed parameter.
static func _is_usable(target: Variant) -> bool:
	return is_instance_valid(target) and (target as Node3D).is_inside_tree()


func get_ground_basis() -> Basis:
	if not is_instance_valid(camera) or not camera.is_inside_tree():
		return Basis.IDENTITY
	var forward: Vector3 = -camera.global_basis.z
	forward.y = 0.0
	if forward.length_squared() < 0.001:
		forward = camera.global_basis.y
		forward.y = 0.0
	return Basis.looking_at(forward.normalized(), Vector3.UP)
