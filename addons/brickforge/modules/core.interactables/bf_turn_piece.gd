@tool
class_name BFTurnPiece
extends BFInteractable
## Piece that turns in steps: statue, mirror, pipe or dial. A puzzle is solved when all pieces of its group are right.

@export var puzzle: StringName = &"puzzle_1"
@export_range(2, 12) var steps: int = 4
@export var start_step: int = 1
@export var goal_step: int = 0
@export var size: Vector3 = Vector3(0.8, 1.6, 0.8)
@export var color: Color = Color("7d8a99")

var step: int = 0
var _visual: Node3D


func _ready() -> void:
	add_to_group(&"bf_turn_piece")
	step = start_step
	_visual = show_body(size, color)
	if prop.is_empty():
		var nose: BoxMesh = BoxMesh.new()
		nose.size = Vector3(0.24, 0.24, 0.5)
		_visual.add_child(BFShape.mesh(nose, Color("f2cd37"), Vector3(0.0, size.y * 0.7, size.z * 0.5)))
	_visual.rotation.y = TAU * step / steps


func _on_begin(character: BFCharacter) -> void:
	step = (step + 1) % steps
	create_tween().tween_property(_visual, ^"rotation:y", _visual.rotation.y + TAU / steps, 0.2)
	BFAudio.get_default().play_at(&"switch", global_position)
	for node: Node in get_tree().get_nodes_in_group(&"bf_turn_piece"):
		var piece: BFTurnPiece = node
		if piece.puzzle == puzzle and piece.step != piece.goal_step:
			return
	BFAudio.get_default().play_at(&"build_done", global_position)
	for node: Node in get_tree().get_nodes_in_group(&"bf_turn_piece"):
		var piece: BFTurnPiece = node
		if piece.puzzle == puzzle:
			piece.is_enabled = false
			piece.activate(character)
