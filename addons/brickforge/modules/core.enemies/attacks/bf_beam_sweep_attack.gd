@tool
class_name BFBeamSweepAttack
extends BFEnemyAttack
## A beam near the ground turns around the boss. Jump over it.

@export_range(30.0, 720.0, 10.0) var degrees: float = 270.0
@export_range(20.0, 360.0, 5.0) var degrees_per_second: float = 90.0
@export_range(2.0, 40.0, 0.5) var length: float = 12.0
@export_range(0.1, 3.0, 0.05) var height: float = 0.45
@export_range(1, 6) var beams: int = 1
@export var color: Color = Color("ff3060")

var _start: float = 0.0
var _side: float = 1.0
var _nodes: Array[MeshInstance3D] = []
var _hit_at: Dictionary[BFCharacter, float] = {}


func get_title() -> String:
	return "Beam Sweep"


func _begin(brain: BFEnemyBrain) -> void:
	_side = 1.0 if randf() < 0.5 else -1.0
	# Begins behind the back of the target.
	_start = atan2(brain.character.facing.x, brain.character.facing.z) - _side * 1.2
	for index: int in beams:
		var box: BoxMesh = BoxMesh.new()
		box.size = Vector3(0.18, 0.18, 1.0)
		var node: MeshInstance3D = BFShape.mesh(box, color, Vector3.ZERO, true)
		brain.level.add_effect(node)
		_nodes.append(node)
	BFAudio.get_default().play_at(&"beam", brain.character.global_position, 0.6)


func _tick(brain: BFEnemyBrain, _delta: float) -> bool:
	var turned: float = time * degrees_per_second
	for index: int in _nodes.size():
		var angle: float = _start + _side * deg_to_rad(turned) + TAU * index / beams
		var direction: Vector3 = Vector3(sin(angle), 0.0, cos(angle))
		var from: Vector3 = brain.character.global_position + Vector3.UP * height
		var to: Vector3 = brain.character.get_context().stop_at_wall(from, from + direction * length)
		_nodes[index].global_transform = Transform3D(Basis.looking_at(direction).scaled_local(Vector3(1.0, 1.0, maxf(from.distance_to(to), 0.1))), (from + to) * 0.5)
		if index == 0:
			brain.character.facing = direction
		_burn(brain, from, to)
	return turned >= degrees


func _burn(brain: BFEnemyBrain, from: Vector3, to: Vector3) -> void:
	for hero: BFCharacter in brain.level.get_party():
		if not hero.is_alive() or time < _hit_at.get(hero, -1.0):
			continue
		var closest: Vector3 = Geometry3D.get_closest_point_to_segment(hero.global_position + Vector3.UP * minf(height, 0.9), from, to)
		if hero.hurtbox.distance_to(closest) < 0.15:
			_hit_at[hero] = time + 1.0
			var hit: BFHit = make_hit(brain)
			hit.knockback = (hero.global_position - brain.character.global_position).normalized() * 5.0
			hero.take_hit(hit)


func _end(_brain: BFEnemyBrain) -> void:
	for node: MeshInstance3D in _nodes:
		node.queue_free()
	_nodes.clear()
