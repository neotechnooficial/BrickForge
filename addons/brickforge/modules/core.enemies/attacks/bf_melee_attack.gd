@tool
class_name BFMeleeAttack
extends BFEnemyAttack
## Walks to a hero and strikes several times.

@export_range(1, 8) var blows: int = 3

var _done: int = 0
var _wait: float = 0.0


func get_title() -> String:
	return "Blows"


func _tick(brain: BFEnemyBrain, delta: float) -> bool:
	_wait -= delta
	if brain.target == null or time > 6.0:
		return true
	if brain.behavior.get_gap() > brain.character.def.melee_reach * 0.7:
		brain.behavior.walk_to(brain.target.global_position, 0.3, delta, 1.2)
	elif _wait <= 0.0:
		brain.character.face_towards(brain.target.global_position)
		brain.character.play_action(StringName("attack_%d" % (_done % 3 + 1)), 0.35)
		hit_area(brain, brain.character.global_position + brain.character.facing * brain.character.def.melee_reach * 0.6 + Vector3.UP * 0.8, brain.character.def.melee_reach * 0.8)
		BFAudio.get_default().play_at(&"swing", brain.character.global_position, 0.7)
		_wait = 0.5
		_done += 1
	return _done >= blows
