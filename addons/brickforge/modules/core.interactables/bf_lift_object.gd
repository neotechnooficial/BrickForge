@tool
class_name BFLiftObject
extends BFInteractable
## Object that is moved from a distance by Force, telekinesis or magic. Hold special to move it along its path.

@export var size: Vector3 = Vector3(1.2, 0.96, 1.2)
@export var color: Color = Color("8a8f98")
@export var glow: Color = Color(0.45, 0.7, 1.0)
## Points relative to the start position. The last one is the goal.
@export var path: PackedVector3Array = PackedVector3Array([Vector3(0.0, 2.0, 0.0), Vector3(0.0, 2.0, -4.0)])
@export var speed: float = 3.0
## Glides back when it is released too early.
@export var returns: bool = true
## Turn in degrees at the goal.
@export var goal_turn: float = 0.0

var progress: float = 0.0
var _home: Vector3
var _body: AnimatableBody3D
var _length: float = 0.0


func _ready() -> void:
	use_animation = &"force"
	radius = maxf(radius, 6.0)
	_home = position
	_body = AnimatableBody3D.new()
	_body.sync_to_physics = false
	_body.collision_layer = BF.LAYER_WORLD
	_body.collision_mask = 0
	var box: BoxShape3D = BoxShape3D.new()
	size = BFObjectVisuals.get_size(prop, size)
	box.size = size
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = box
	shape.position.y = size.y * 0.5
	_body.add_child(shape)
	_body.add_child(BFObjectVisuals.make(prop, size, color))
	add_child(_body)
	var previous: Vector3 = Vector3.ZERO
	for point: Vector3 in path:
		_length += previous.distance_to(point)
		previous = point


func _physics_process(delta: float) -> void:
	if returns and is_enabled and users.is_empty() and progress > 0.0:
		_set_progress(maxf(progress - delta * speed / _length, 0.0))


func _on_hold(character: BFCharacter, delta: float) -> void:
	if not is_group_ready():
		return
	BFVfx.get_default().beam(character.global_position + Vector3.UP * 1.1 + character.facing * 0.4, global_position + Vector3.UP * size.y * 0.5, glow, 0.04, 0.03)
	_set_progress(minf(progress + delta * speed / maxf(_length, 0.01), 1.0))
	if progress >= 1.0:
		is_enabled = false
		release_users()
		BFAudio.get_default().play_at(&"build_done", global_position)
		BFVfx.get_default().sparkle(global_position + Vector3.UP * size.y * 0.5, glow, 20)
		activate(character)


func _set_progress(value: float) -> void:
	progress = value
	var left: float = progress * _length
	var previous: Vector3 = Vector3.ZERO
	for point: Vector3 in path:
		var part: float = previous.distance_to(point)
		if left <= part and part > 0.0:
			position = _home + basis * previous.lerp(point, left / part)
			break
		left -= part
		previous = point
	if progress >= 1.0 and not path.is_empty():
		position = _home + basis * path[-1]
	_body.rotation.y = deg_to_rad(goal_turn) * smoothstep(0.5, 1.0, progress)


func get_use_point(_character: BFCharacter) -> Vector3:
	return global_position


func is_in_range(character: BFCharacter) -> bool:
	return global_position.distance_to(character.global_position) <= radius + _length if character in users else global_position.distance_to(character.global_position) <= radius


func describe_for_solver(info: BFSolveInfo) -> void:
	info.reach = radius
	info.reach_up = 12.0
	if not path.is_empty():
		info.move_offset = basis * path[path.size() - 1]
		info.opens.append(info.name)
