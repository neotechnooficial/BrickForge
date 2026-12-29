@tool
class_name BFFlyingBehavior
extends BFEnemyBehavior
## Hovers out of reach, then swoops down. Shoots instead when the figure has an ability.

const HEIGHT: float = 3.0

var _swoop: float = 0.0


func setup() -> void:
	character.mode = BFCharacter.Mode.FLY


func think(delta: float) -> void:
	if character.mode == BFCharacter.Mode.NORMAL:
		character.mode = BFCharacter.Mode.FLY
		character.velocity.y = 3.0
	if target == null:
		_keep_height(brain.home.y + HEIGHT)
		idle(delta)
		return
	pause -= delta
	if _swoop > 0.0:
		_swoop -= delta
		_keep_height(target.global_position.y + 0.3)
		walk_to(target.global_position, 0.2, delta, 1.6)
		if get_gap() < character.def.melee_reach and absf(character.global_position.y - target.global_position.y) < 1.2:
			var hit: BFHit = BFHit.make(character, character.def.melee_damage, character.def.melee_tags).with_points(character.def.melee_points)
			hit.knockback = character.facing * 4.0
			target.take_hit(hit)
			_swoop = 0.0
			character.play_action(&"attack_1", 0.3)
		if _swoop <= 0.0:
			pause = BFEnemySystem.get_pause(def.attack_pause)
			BFEnemySystem.get_default().end_turn(brain)
		return
	_keep_height(target.global_position.y + HEIGHT)
	if is_ready_to_strike(delta):
		if character.abilities.is_empty():
			_swoop = 1.6
		else:
			shoot(target.hurtbox.get_center())
			pause = BFEnemySystem.get_pause(def.attack_pause)
			BFEnemySystem.get_default().end_turn(brain)
	elif windup < 0.0 and pause <= 0.0 and get_gap() < 7.0 and BFEnemySystem.get_default().take_turn(brain):
		warn()
	circle(delta, 4.0)


func _keep_height(wanted: float) -> void:
	character.intent.climb = clampf((wanted - character.global_position.y) * 1.2, -1.0, 1.0)


func interrupted() -> void:
	super()
	_swoop = 0.0
