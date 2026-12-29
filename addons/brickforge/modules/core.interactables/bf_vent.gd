@tool
class_name BFVent
extends BFInteractable
## Small opening. Tiny characters crawl through to another vent.

## Name of the vent on the other side.
@export var exit: StringName = &""
## Extra points on the way, relative to this vent.
@export var path: PackedVector3Array = PackedVector3Array()
@export var speed: float = 7.0


func _ready() -> void:
	var frame: Node3D = Node3D.new()
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(0.9, 0.9, 0.12)
	frame.add_child(BFShape.mesh(box, Color("5a5f66"), Vector3(0.0, 0.45, 0.0)))
	var hole: BoxMesh = BoxMesh.new()
	hole.size = Vector3(0.7, 0.7, 0.14)
	frame.add_child(BFShape.mesh(hole, Color("101318"), Vector3(0.0, 0.45, 0.0)))
	show_body(Vector3(0.9, 0.9, 0.12), Color("5a5f66"), false, frame)


func _on_begin(character: BFCharacter) -> void:
	var other: BFLevelObject = level.find_object(exit) if level != null else null
	if other == null:
		return
	character.stop_using()
	var points: PackedVector3Array = PackedVector3Array([global_position])
	for point: Vector3 in path:
		points.append(global_transform * point)
	points.append(other.global_position)
	points.append(other.global_position + other.global_basis.z * 0.9)
	character.visual.visible = false
	BFAudio.get_default().play_at(&"door", global_position, 1.8)
	(BF.service(&"movement") as BFMovementController).start_travel(character, points, speed, func() -> void:
		character.visual.visible = true
		activate(character))


func describe_for_solver(info: BFSolveInfo) -> void:
	info.set_meta(&"exit", exit)
