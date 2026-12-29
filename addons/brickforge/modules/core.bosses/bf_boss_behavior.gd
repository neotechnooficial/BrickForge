@tool
class_name BFBossBehavior
extends BFEnemyBehavior
## Base class for bosses controlled by code. Register it: api.registry.register(&"boss_behaviors", &"me.dragon", MyDragon)
## Phases, health, arena changes, weak points and the HUD still come from the definition and [BFBoss].

var boss: BFBoss


## A phase starts. [param index] begins with 0.
func phase_started(_index: int, _phase: BFBossPhase) -> void:
	pass


## Extra rule for hits. The rule of the phase was already checked.
func accepts_hit(_hit: BFHit) -> bool:
	return true


## True while the boss rests. Used by the rule "after attack".
func is_open() -> bool:
	return character.stun_time > 0.0


## All attacks must end now: a new phase starts or the boss is defeated.
func stop_attacks() -> void:
	pass


func noticed() -> void:
	pass


func interrupted() -> void:
	super()
	stop_attacks()
