@tool
class_name BFPushBlock
extends BFLevelObject
## Block that is pushed along a line by walking into it. Activates its targets at the end.

@export var size: Vector3 = Vector3(1.6, 1.44, 1.6)
@export var color: Color = Color("c49a4a")
## Where it can go, relative to the start.
@export var travel: Vector3 = Vector3(0.0, 0.0, -4.0)
@export var speed: float = 1.8
@export var required: BFTagRequirement = BFTagRequirement.new()
@export var opens: Array[StringName] = []
## Stays at the end.
@export var locks: bool = true
@export_file("*.tres") var prop: String = ""

var progress: float = 0.0
var is_done: bool = false
var _home: Vector3


func _ready() -> void:
	_home = position
	size = BFObjectVisuals.get_size(prop, size)
	var body: AnimatableBody3D = AnimatableBody3D.new()
	body.sync_to_physics = false
	body.collision_layer = BF.LAYER_WORLD
	body.collision_mask = 0
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = box
	shape.position.y = size.y * 0.5
	body.add_child(shape)
	body.add_child(BFObjectVisuals.make(prop, size, color))
	add_child(body)


func _physics_process(delta: float) -> void:
	if not is_enabled or is_done and locks:
		return
	var axis: Vector3 = (global_basis * travel).normalized()
	var push: float = 0.0
	for node: Node in get_tree().get_nodes_in_group(BFCharacter.GROUP):
		var character: BFCharacter = node
		if not character.is_alive() or not character.is_on_floor() or not required.matches(character.get_tags()):
			continue
		var local: Vector3 = global_transform.affine_inverse() * character.global_position
		var reach: float = character.def.radius + 0.12
		if absf(local.x) > size.x * 0.5 + reach or absf(local.z) > size.z * 0.5 + reach or local.y > size.y * 0.7 or local.y < -0.5:
			continue
		var towards: Vector3 = global_position - character.global_position
		towards.y = 0.0
		var along: float = character.intent.move.dot(axis)
		if absf(along) > 0.6 and signf(towards.dot(axis)) == signf(along):
			push = along
			character.play_action(&"push", 0.15)
	if is_zero_approx(push):
		return
	progress = clampf(progress + push * speed * delta / maxf(travel.length(), 0.01), 0.0, 1.0)
	position = _home + basis * travel * progress
	if progress >= 1.0 and not is_done:
		is_done = true
		BFAudio.get_default().play_at(&"switch", global_position)
		send(&"activated")
		for target_name: StringName in opens:
			var target: BFLevelObject = level.find_object(target_name) if level != null else null
			if target != null:
				target.run_action(&"open")


func get_logic_events() -> Array[StringName]:
	return [&"activated"]


func describe_for_solver(info: BFSolveInfo) -> void:
	info.reach = maxf(size.x, size.z) * 0.5 + 1.0
	info.move_offset = basis * travel
	info.opens.append(info.name)
