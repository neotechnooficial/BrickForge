@tool
class_name BFShieldAttack
extends BFEnemyAttack
## Raises a shield for some seconds. Nothing hurts the boss, and touching it does.

@export_range(0.5, 30.0, 0.5) var seconds: float = 4.0
@export var color: Color = Color("50a0ff")
## Gives hearts back, in half hearts per second.
@export_range(0.0, 10.0, 0.5) var heals: float = 0.0

var _bubble: MeshInstance3D
var _hit_wait: float = 0.0
var _healed: float = 0.0


func get_title() -> String:
	return "Shield"


func _begin(brain: BFEnemyBrain) -> void:
	brain.character.is_invincible = true
	var sphere: SphereMesh = SphereMesh.new()
	sphere.radius = brain.character.def.height * 0.72
	sphere.height = sphere.radius * 2.0
	_bubble = BFShape.mesh(sphere, Color(color, 0.35), Vector3.UP * brain.character.def.height * 0.5, true)
	brain.character.add_child(_bubble)


func _tick(brain: BFEnemyBrain, delta: float) -> bool:
	_hit_wait -= delta
	if _hit_wait <= 0.0 and hit_area(brain, brain.character.global_position + Vector3.UP * 0.8, brain.character.def.height * 0.75) > 0:
		_hit_wait = 0.8
	_healed += heals * delta
	if _healed >= 1.0:
		_healed -= 1.0
		brain.character.heal(1)
	return time > seconds


func _end(brain: BFEnemyBrain) -> void:
	brain.character.is_invincible = false
	if is_instance_valid(_bubble):
		_bubble.queue_free()
