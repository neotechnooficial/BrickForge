@tool
class_name BFGrabAttack
extends BFEnemyAttack
## Catches a hero in front and throws them away. Friends can free them by hitting the boss.

@export_range(1.0, 8.0, 0.1) var reach: float = 2.6
@export_range(0.2, 4.0, 0.1) var hold_seconds: float = 1.2

var _victim: BFCharacter
var _health: int = 0


func get_title() -> String:
	return "Grab"


func _begin(brain: BFEnemyBrain) -> void:
	brain.character.play_action(&"throw", 0.5)
	_health = brain.character.health
	for hero: BFCharacter in brain.level.get_party():
		if hero.can_act() and hero.invulnerable_time <= 0.0 and hero.mode == BFCharacter.Mode.NORMAL and hero.global_position.distance_to(brain.character.global_position + brain.character.facing * reach * 0.5) < reach:
			_victim = hero
			hero.stop_using()
			hero.mode = BFCharacter.Mode.CARRIED
			break


func _tick(brain: BFEnemyBrain, _delta: float) -> bool:
	if not is_instance_valid(_victim) or not _victim.is_alive():
		return time > 0.4
	if brain.character.health < _health:
		return true
	_victim.global_position = brain.character.global_position + Vector3.UP * (brain.character.def.height + 0.1)
	_victim.velocity = Vector3.ZERO
	if time < hold_seconds:
		return false
	var thrown: BFCharacter = _victim
	_end(brain)
	var hit: BFHit = make_hit(brain)
	hit.knockback = brain.character.facing * 11.0 + Vector3.UP * 5.0
	thrown.global_position = brain.character.global_position + brain.character.facing * (brain.character.def.radius + 0.8) + Vector3.UP
	thrown.take_hit(hit)
	return true


func _end(_brain: BFEnemyBrain) -> void:
	if is_instance_valid(_victim) and _victim.mode == BFCharacter.Mode.CARRIED:
		_victim.mode = BFCharacter.Mode.NORMAL
	_victim = null
