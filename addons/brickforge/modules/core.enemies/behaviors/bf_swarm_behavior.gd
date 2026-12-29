@tool
class_name BFSwarmBehavior
extends BFEnemyBehavior
## Small and many. Runs at heroes, bites and hops back.

var _retreat: float = 0.0


func think(delta: float) -> void:
	if target == null:
		idle(delta)
		return
	pause -= delta
	_retreat -= delta
	if _retreat > 0.0:
		walk_to(character.global_position * 2.0 - target.global_position, 0.1, delta)
	elif get_gap() > 0.35:
		walk_to(target.global_position + Vector3(sin(pause * 5.0), 0.0, cos(pause * 5.0)) * 0.5, 0.1, delta)
	elif pause <= 0.0:
		look_at_target()
		strike()
		pause = BFEnemySystem.get_pause(def.attack_pause)
		_retreat = 0.5
