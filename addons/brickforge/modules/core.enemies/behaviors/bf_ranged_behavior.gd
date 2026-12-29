@tool
class_name BFRangedBehavior
extends BFEnemyBehavior
## Keeps its distance and shoots.


func think(delta: float) -> void:
	if target == null:
		idle(delta)
		return
	pause -= delta
	if windup >= 0.0:
		look_at_target()
		if is_ready_to_strike(delta):
			shoot(target.hurtbox.get_center())
			pause = BFEnemySystem.get_pause(def.attack_pause) * randf_range(0.8, 1.3)
			BFEnemySystem.get_default().end_turn(brain)
		return
	var gap: float = get_gap()
	if gap < def.shoot_distance * 0.4:
		var away: Vector3 = character.global_position * 2.0 - target.global_position
		walk_to(away, 0.2, delta, 0.8)
	elif gap > def.shoot_distance or not can_see_target():
		walk_to(target.global_position, 0.3, delta, 0.9)
	else:
		look_at_target()
		if pause <= 0.0 and BFEnemySystem.get_default().take_turn(brain):
			warn()
