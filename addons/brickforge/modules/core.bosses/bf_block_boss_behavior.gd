@tool
class_name BFBlockBossBehavior
extends BFBossBehavior
## Runs the attack blocks of the current phase.

var _phase: BFBossPhase
var _next: int = 0
var _running: BFEnemyAttack
var _rest: float = 0.0


func phase_started(_index: int, phase: BFBossPhase) -> void:
	_phase = phase
	_next = 0
	_rest = 0.0
	pause = 0.8


func is_open() -> bool:
	return _rest > 0.0 or super()


func stop_attacks() -> void:
	if _running != null:
		_running.stop(brain)
		_running = null


func think(delta: float) -> void:
	if _running != null:
		if _running.update(brain, delta):
			_rest = _running.rest_seconds
			_running = null
			if _rest > 0.4 and _phase.vulnerable == BFBossPhase.Vulnerable.AFTER_ATTACK:
				BFVfx.get_default().sparkle(character.global_position + Vector3.UP * (character.def.height + 0.3), Color("ffe95a"), 12)
		return
	if _rest > 0.0:
		_rest -= delta
		return
	if target == null or _phase == null:
		idle(delta)
		return
	pause -= delta
	if pause <= 0.0 and not _phase.attacks.is_empty():
		pause = BFEnemySystem.get_pause(_phase.pause)
		_running = _choose().duplicate() as BFEnemyAttack
		_running.start(brain)
	elif get_gap() > 3.0:
		walk_to(target.global_position, 1.5, delta, 0.6 * _phase.speed_factor)
	else:
		look_at_target()


func _choose() -> BFEnemyAttack:
	if _phase.order != "random":
		_next += 1
		return _phase.attacks[(_next - 1) % _phase.attacks.size()]
	var total: float = 0.0
	for attack: BFEnemyAttack in _phase.attacks:
		total += attack.weight
	var pick: float = randf() * total
	for attack: BFEnemyAttack in _phase.attacks:
		pick -= attack.weight
		if pick <= 0.0:
			return attack
	return _phase.attacks[-1]
