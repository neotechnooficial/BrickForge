@tool
class_name BFMeleeBehavior
extends BFEnemyBehavior
## Runs to a hero, warns and strikes. Waits for its turn when others attack.


func think(delta: float) -> void:
	if target == null:
		idle(delta)
		return
	pause -= delta
	if windup >= 0.0:
		look_at_target()
		if is_ready_to_strike(delta):
			strike()
			pause = BFEnemySystem.get_pause(def.attack_pause) * randf_range(0.8, 1.3)
			BFEnemySystem.get_default().end_turn(brain)
		return
	var reach: float = character.def.melee_reach * 0.8
	if get_gap() > maxf(reach, 0.3):
		if get_gap() < 3.0 and pause > 0.4:
			circle(delta, 2.2)
		else:
			walk_to(target.global_position, 0.2, delta)
	elif pause <= 0.0 and BFEnemySystem.get_default().take_turn(brain):
		look_at_target()
		warn()
	else:
		circle(delta, 1.6)
