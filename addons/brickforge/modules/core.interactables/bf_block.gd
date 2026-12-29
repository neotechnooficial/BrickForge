@tool
class_name BFBlock
extends BFLevelObject
## Solid block for floors, walls and platforms. It can move between two places.

@export var size: Vector3 = Vector3(4.0, 0.48, 4.0)
@export var color: Color = Color("4b9f4a")
@export var show_studs: bool = true
## Offset of the second position. Zero stays in place.
@export var move_offset: Vector3 = Vector3.ZERO
@export_range(0.2, 30.0, 0.1) var move_seconds: float = 2.0
## Moves back and forth all the time. Otherwise the actions open and close move it.
@export var moves_always: bool = false
@export var time_group: StringName = &"platforms"

var is_open: bool = false

var _home: Vector3
var _progress: float = 0.0
var _direction: float = 1.0
var _body: AnimatableBody3D


func _ready() -> void:
	_home = position
	_body = AnimatableBody3D.new()
	_body.collision_layer = BF.LAYER_WORLD
	_body.collision_mask = 0
	_body.sync_to_physics = false
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	var collision: CollisionShape3D = CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = size.y * 0.5
	_body.add_child(collision)
	_body.add_child(BFObjectVisuals.make("", size, color) if show_studs else BFShape.brick(size, color, false))
	add_child(_body)


func _physics_process(delta: float) -> void:
	if move_offset.is_zero_approx():
		return
	if moves_always:
		if not is_enabled:
			return
		delta = BF.api.time.scaled_delta(time_group, delta)
		_progress += _direction * delta / move_seconds
		if _progress >= 1.0 or _progress <= 0.0:
			_direction = -_direction
	else:
		_progress = move_toward(_progress, 1.0 if is_open else 0.0, delta / move_seconds)
	_progress = clampf(_progress, 0.0, 1.0)
	position = _home + basis * move_offset * smoothstep(0.0, 1.0, _progress)


func open() -> void:
	if not is_open:
		is_open = true
		BFAudio.get_default().play_at(&"door", global_position)
		send(&"opened")


func close() -> void:
	is_open = false


func get_logic_events() -> Array[StringName]:
	return [&"opened"]


func get_logic_actions() -> Array[StringName]:
	var actions: Array[StringName] = super()
	actions.append_array([&"open", &"close"])
	return actions


func run_action(action: StringName, argument: Variant = null) -> void:
	match action:
		&"open":
			open()
		&"close":
			close()
		_:
			super(action, argument)


func describe_for_solver(info: BFSolveInfo) -> void:
	info.move_offset = basis * move_offset
	info.moves_always = moves_always
