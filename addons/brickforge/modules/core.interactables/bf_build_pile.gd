@tool
class_name BFBuildPile
extends BFInteractable
## Loose bricks. Hold special to build them into something.

## Seconds for one builder.
@export_range(0.5, 20.0, 0.1) var build_seconds: float = 2.0
@export var size: Vector3 = Vector3(1.2, 1.44, 1.2)
@export var color: Color = Color("3a7bd5")
@export var studs: int = 100
## Whether the finished object blocks the way or can be stood on.
@export var solid: bool = true

var progress: float = 0.0
var is_built: bool = false

var _loose: Array[Node3D] = []
var _goals: PackedVector3Array = PackedVector3Array()
var _clock: float = 0.0
var _tick: float = 0.0


func _ready() -> void:
	use_animation = &"build"
	var data: BFPropData = BFObjectVisuals.load_prop(prop)
	if data != null and data.bricks.size() > 0:
		_use_real_bricks(data)
	for index: int in 10 if _loose.is_empty() else 0:
		var tint: Color = color.lightened(0.12 * (index % 3)) if index % 4 != 3 else Color("f2cd37")
		var brick: Node3D = BFShape.brick(Vector3(0.38, 0.18, 0.38), tint)
		brick.position = _pile_place(index)
		brick.rotation = Vector3(0.0, index * 0.9, 0.0)
		add_child(brick)
		_loose.append(brick)


## The bricks of the prop lie around and fly to their places in the order they were built.
func _use_real_bricks(data: BFPropData) -> void:
	var amount: int = mini(data.bricks.size(), 40)
	for index: int in amount:
		@warning_ignore("integer_division")
		var first: int = index * data.bricks.size() / amount
		@warning_ignore("integer_division")
		var last: int = (index + 1) * data.bricks.size() / amount
		var middle: Vector3 = data.bricks.get_brick_aabb(first).get_center()
		var brick: Node3D = Node3D.new()
		var view: Node3D = BFBrickBaker.make_node(data.bricks, PackedInt32Array(range(first, last)), false)
		view.position = -middle
		brick.add_child(view)
		add_child(brick)
		_loose.append(brick)
		_goals.append(middle)


func _pile_place(index: int) -> Vector3:
	var angle: float = index * 2.4
	return Vector3(cos(angle), 0.0, sin(angle)) * (0.18 + (0.05 if _goals.is_empty() else 0.02) * index) + Vector3.UP * 0.12 * (index % 3)


func _process(delta: float) -> void:
	if is_built or not is_enabled:
		return
	_clock += delta
	for index: int in _loose.size():
		# Bricks bounce so players notice them, and fly together while building.
		var hop: float = absf(sin(_clock * (9.0 if not users.is_empty() else 3.0) + index)) * (0.25 if not users.is_empty() else 0.06)
		var goal: Vector3 = _goals[index] if index < _goals.size() else Vector3(0.0, size.y * (index + 0.5) / _loose.size(), 0.0)
		var done: float = clampf(progress * _loose.size() - index, 0.0, 1.0)
		_loose[index].position = _pile_place(index).lerp(goal, done) + Vector3.UP * hop * (1.0 - done)


func _on_hold(_character: BFCharacter, delta: float) -> void:
	if is_built or not is_group_ready():
		return
	# Every builder adds speed.
	progress += delta * build_speed_factor / build_seconds
	_tick += delta
	if _tick > 0.12:
		_tick = 0.0
		BFAudio.get_default().play_at(&"build", global_position, 0.8 + progress)
	if progress >= 1.0:
		finish(_character)


## Raised by the extra "fast build".
static var build_speed_factor: float = 1.0


func finish(character: BFCharacter = null) -> void:
	if is_built:
		return
	is_built = true
	is_enabled = false
	progress = 1.0
	release_users()
	for brick: Node3D in _loose:
		brick.queue_free()
	_loose.clear()
	if reveals.is_empty() or not prop.is_empty():
		add_child(BFObjectVisuals.make(prop, size, color))
		if solid:
			add_child(BFObjectVisuals.make_body(prop, size, BF.LAYER_WORLD))
	BFVfx.get_default().sparkle(global_position + Vector3.UP * size.y * 0.5, Color("ffe08a"), 24)
	BFAudio.get_default().play_at(&"build_done", global_position)
	if BFStudField.current != null:
		BFStudField.current.drop(global_position + Vector3.UP * size.y, studs)
	BF.api.events.emit(&"build_completed", {&"pile": self, &"character": character})
	send(&"built", {&"character": character})
	activate(character)


func get_logic_events() -> Array[StringName]:
	return [&"built", &"activated"]


func describe_for_solver(info: BFSolveInfo) -> void:
	info.studs = studs
	info.events = [&"activated", &"built"]
