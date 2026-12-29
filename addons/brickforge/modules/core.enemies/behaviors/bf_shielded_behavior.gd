@tool
class_name BFShieldedBehavior
extends BFMeleeBehavior
## Holds a shield in front. A charged attack, a plunge or a hit from behind gets through.


func setup() -> void:
	character.def = character.def.duplicate() as BFCharacterDef
	character.def.can_block = true


func think(delta: float) -> void:
	super(delta)
	if target != null and windup < 0.0 and not character.intent.is_held(&"attack") and character.attack_cooldown <= 0.0 and get_gap() < 3.5:
		# The guard goes up when a hero is near. Turning is slow, so walking around helps.
		character.intent.set_held(&"guard", true)
		character.intent.move = character.intent.move.limit_length(0.29)


func look_at_target() -> void:
	var wanted: Vector3 = ((target.global_position - character.global_position) * Vector3(1.0, 0.0, 1.0)).normalized()
	if wanted.length_squared() > 0.5:
		character.facing = BFCharacter.turn(character.facing, wanted, 0.05)
