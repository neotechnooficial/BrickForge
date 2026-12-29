@tool
class_name BFFearZone
extends BFLevelObject
## Characters with this fear refuse to walk in.

@export var fear: StringName = &"snakes"
@export var size: Vector3 = Vector3(4.0, 3.0, 4.0)


func _ready() -> void:
	# After the characters have moved.
	process_physics_priority = 10


func _physics_process(_delta: float) -> void:
	if not is_enabled:
		return
	for node: Node in get_tree().get_nodes_in_group(BFCharacter.GROUP):
		var character: BFCharacter = node
		if fear not in character.def.fears or character.has_tag(&"fearless"):
			continue
		var local: Vector3 = global_transform.affine_inverse() * character.global_position
		var inside: Vector3 = size * 0.5 - local.abs()
		if inside.x <= 0.0 or inside.z <= 0.0 or local.y < -0.5 or local.y > size.y:
			continue
		if inside.x < inside.z:
			local.x = signf(local.x) * size.x * 0.5
		else:
			local.z = signf(local.z) * size.z * 0.5
		character.global_position = global_transform * local
		character.play_action(&"scared", 0.4)


func get_logic_actions() -> Array[StringName]:
	return [&"enable", &"disable", &"remove"]


func describe_for_solver(info: BFSolveInfo) -> void:
	info.required = null
	info.danger.append([global_transform, size, StringName("fear:" + String(fear))])
