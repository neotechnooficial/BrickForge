@tool
class_name BFTurretBehavior
extends BFEnemyBehavior
## Stands still and fires three shots in a row.

var _shots: int = 0
var _shot_wait: float = 0.0


func think(delta: float) -> void:
	character.velocity.x = 0.0
	character.velocity.z = 0.0
	if target == null:
		return
	look_at_target()
	pause -= delta
	_shot_wait -= delta
	if _shots > 0:
		if _shot_wait <= 0.0:
			_shots -= 1
			_shot_wait = 0.28
			shoot(target.hurtbox.get_center())
	elif is_ready_to_strike(delta):
		_shots = 3
		pause = BFEnemySystem.get_pause(def.attack_pause) + 0.9
	elif windup < 0.0 and pause <= 0.0 and can_see_target():
		warn()


func interrupted() -> void:
	super()
	_shots = 0
