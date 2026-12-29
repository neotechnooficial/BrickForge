@tool
class_name BFClimbSurface
extends BFLevelObject
## Ladder or climbing wall. +Z points away from the wall. Walk into it to climb.

@export var size: Vector2 = Vector2(0.8, 3.84)
## Leave empty for ladders everybody can use.
@export var required: BFTagRequirement = BFTagRequirement.new()
@export var color: Color = Color("a07a4a")


func _ready() -> void:
	var is_wall: bool = not required.is_empty()
	var rungs: int = int(size.y / (0.48 if is_wall else 0.4))
	for index: int in rungs:
		var width: float = size.x if not is_wall else 0.3
		var box: BoxMesh = BoxMesh.new()
		box.size = Vector3(width, 0.08 if not is_wall else 0.2, 0.12)
		var x: float = 0.0 if not is_wall else sin(index * 2.4) * size.x * 0.35
		add_child(BFShape.mesh(box, color, Vector3(x, (index + 0.5) * size.y / rungs, 0.06)))
	if not is_wall:
		for side: float in [-0.5, 0.5]:
			var rail: BoxMesh = BoxMesh.new()
			rail.size = Vector3(0.08, size.y, 0.1)
			add_child(BFShape.mesh(rail, color.darkened(0.2), Vector3(size.x * side, size.y * 0.5, 0.05)))


func _physics_process(_delta: float) -> void:
	if not is_enabled:
		return
	for node: Node in get_tree().get_nodes_in_group(BFCharacter.GROUP):
		var character: BFCharacter = node
		if character.mode != BFCharacter.Mode.NORMAL or character.def.height > 3.0:
			continue
		var local: Vector3 = global_transform.affine_inverse() * character.global_position
		var is_near: bool = absf(local.x) < size.x * 0.5 + 0.1 and local.z > -0.2 and local.z < character.def.radius + 0.35 and local.y > -0.3 and local.y < size.y - 0.3
		if is_near and -(global_basis.inverse() * character.intent.move).z > 0.4 and required.matches(character.get_tags()):
			(BF.service(&"movement") as BFMovementController).start_climb(character, self, size)


func describe_for_solver(info: BFSolveInfo) -> void:
	info.required = null
	info.add_way(global_transform * Vector3(0.0, 0.0, 0.6), global_transform * Vector3(0.0, size.y + 0.1, -0.7), required, true)
