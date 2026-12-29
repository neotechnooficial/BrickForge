@tool
class_name BFSpawnerBehavior
extends BFEnemyBehavior
## Stays away from heroes and calls helpers.

var _minions: Array[BFEnemyBrain] = []


func think(delta: float) -> void:
	if target == null:
		idle(delta)
		return
	_minions = _minions.filter(func(minion: Variant) -> bool: return is_instance_valid(minion))
	pause -= delta
	if is_ready_to_strike(delta):
		pause = BFEnemySystem.get_pause(def.minion_seconds)
		_call_minion()
	elif windup < 0.0 and pause <= 0.0 and _minions.size() < def.max_minions:
		warn(0.8)
		character.play_action(&"cast", 0.9)
	elif windup < 0.0 and get_gap() < 5.0:
		walk_to(character.global_position * 2.0 - target.global_position, 0.1, delta, 0.8)
	else:
		look_at_target()


func _call_minion() -> void:
	var helper: BFEnemyDef = BF.api.content.get_item(&"enemies", def.minion) as BFEnemyDef
	if helper == null or helper == def:
		return
	var point: Vector3 = character.global_position + character.facing.rotated(Vector3.UP, randf_range(-1.0, 1.0)) * 1.6 + Vector3.UP * 0.2
	var brain_of_minion: BFEnemyBrain = BFEnemyBrain.create(helper)
	brain_of_minion.enter(brain.level, point, character.facing)
	BFVfx.get_default().sparkle(point + Vector3.UP, Color("b060ff"), 14)
	_minions.append(brain_of_minion)
