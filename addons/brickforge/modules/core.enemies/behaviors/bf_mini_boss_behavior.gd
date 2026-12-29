@tool
class_name BFMiniBossBehavior
extends BFEnemyBehavior
## Uses its list of attacks one after the other and rests in between.

var _next: int = 0
var _running: BFEnemyAttack
var _rest: float = 0.0


func think(delta: float) -> void:
	if _running != null:
		if _running.update(brain, delta):
			_rest = _running.rest_seconds
			_running = null
		return
	if target == null:
		idle(delta)
		return
	if _rest > 0.0:
		_rest -= delta
		look_at_target()
		return
	pause -= delta
	if pause <= 0.0 and not def.attacks.is_empty():
		pause = BFEnemySystem.get_pause(def.attack_pause)
		_running = def.attacks[_next].duplicate() as BFEnemyAttack
		_next = (_next + 1) % def.attacks.size()
		_running.start(brain)
	elif get_gap() > 2.5:
		walk_to(target.global_position, 1.0, delta, 0.8)
	else:
		look_at_target()


func interrupted() -> void:
	super()
	if _running != null:
		_running.stop(brain)
		_running = null
