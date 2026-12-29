@tool
class_name BFSwingPole
extends BFLevelObject
## Bar to swing on. Jump to it, then jump off.

@export var length: float = 1.6
@export var color: Color = Color("c8ccd4")
@export var required: BFTagRequirement = BFTagRequirement.new()


func _ready() -> void:
	var bar: MeshInstance3D = BFShape.cylinder(0.07, length, color)
	bar.rotation.z = PI * 0.5
	bar.position = Vector3.ZERO
	add_child(bar)


func _physics_process(_delta: float) -> void:
	if not is_enabled:
		return
	for node: Node in get_tree().get_nodes_in_group(BFCharacter.GROUP):
		var character: BFCharacter = node
		if character.mode != BFCharacter.Mode.NORMAL or character.is_on_floor() or character.team != &"hero":
			continue
		var local: Vector3 = global_transform.affine_inverse() * (character.global_position + Vector3.UP * character.def.height)
		if absf(local.x) < length * 0.5 + 0.3 and Vector2(local.y, local.z).length() < 0.7 and required.matches(character.get_tags()):
			(BF.service(&"movement") as BFMovementController).start_swing(character, self)


func describe_for_solver(info: BFSolveInfo) -> void:
	info.required = null
	var down: Vector3 = Vector3.DOWN * 3.0
	info.add_way(global_transform * Vector3(0.0, 0.0, 1.5) + down, global_transform * Vector3(0.0, 0.0, -4.0) + down, required, true)
