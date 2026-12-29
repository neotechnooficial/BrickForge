@tool
class_name BFGrapplePoint
extends BFInteractable
## Orange point for grapple hooks: pulls the character up, or pulls an object down.

@export_enum("travel", "pull") var action_kind: String = "travel"
## Where the character lands, relative to this point.
@export var landing: Vector3 = Vector3(0.0, 0.1, -1.5)
@export var speed: float = 14.0


func _ready() -> void:
	radius = maxf(radius, 6.0)
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 0.16
	torus.outer_radius = 0.3
	var ring: MeshInstance3D = BFShape.mesh(torus, Color("ff9d3c"), Vector3.ZERO, true)
	ring.rotation.x = PI * 0.5
	add_child(ring)


## Reach is measured on the ground, because the point hangs high.
func is_in_range(character: BFCharacter) -> bool:
	var offset: Vector3 = global_position - character.global_position
	return offset.y > -1.0 and offset.y < 14.0 and Vector2(offset.x, offset.z).length() <= radius


func _on_begin(character: BFCharacter) -> void:
	BFVfx.get_default().beam(character.global_position + Vector3.UP, global_position, Color("ff9d3c"), 0.3)
	BFAudio.get_default().play_at(&"swing", character.global_position, 0.7)
	character.stop_using()
	if action_kind == "pull":
		is_enabled = false
		BFVfx.get_default().brick_burst(global_position, [Color("ff9d3c")], 6)
		activate(character)
		visible = false
		return
	var goal: Vector3 = global_transform * landing
	var path: PackedVector3Array = PackedVector3Array([Vector3(character.global_position.x, goal.y + 0.4, character.global_position.z).lerp(global_position, 0.5), goal])
	(BF.service(&"movement") as BFMovementController).start_travel(character, path, speed, activate.bind(character))


func describe_for_solver(info: BFSolveInfo) -> void:
	info.reach = radius
	info.reach_up = 14.0
	info.reach_down = 1.0
	if action_kind == "travel":
		info.add_way(global_position, global_transform * landing, required)
