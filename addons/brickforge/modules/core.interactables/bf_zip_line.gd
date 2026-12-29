@tool
class_name BFZipLine
extends BFInteractable
## Cable to slide down.

## End of the cable relative to this object.
@export var end: Vector3 = Vector3(0.0, -3.0, -12.0)
@export var speed: float = 10.0
@export var color: Color = Color("3a3f46")


func _ready() -> void:
	var length: float = end.length()
	var cable: CylinderMesh = CylinderMesh.new()
	cable.top_radius = 0.04
	cable.bottom_radius = 0.04
	cable.height = length
	var node: MeshInstance3D = BFShape.mesh(cable, color, end * 0.5 + Vector3.UP * 2.2)
	node.basis = Basis(Quaternion(Vector3.UP, end.normalized()))
	add_child(node)
	add_child(BFShape.cylinder(0.1, 2.3, color.lightened(0.2)))


func _on_begin(character: BFCharacter) -> void:
	character.stop_using()
	character.play_action(&"celebrate", end.length() / speed)
	BFAudio.get_default().play_at(&"swing", global_position, 0.6)
	(BF.service(&"movement") as BFMovementController).start_travel(character, PackedVector3Array([global_position + Vector3.UP * 0.1, global_transform * end]), speed, activate.bind(character))


func describe_for_solver(info: BFSolveInfo) -> void:
	info.add_way(global_position, global_transform * end, required)
