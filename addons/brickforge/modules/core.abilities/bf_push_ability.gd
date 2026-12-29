@tool
class_name BFPushAbility
extends BFAbility
## Lifts and throws back the enemy in front, like a telekinetic push. Objects that need the tag are used with the same button.

@export var strength: float = 11.0
@export var damage: int = 1
## Exact damage when the game counts health in numbers. 0 converts the damage above.
@export_range(0, 1000000) var damage_points: int = 0
@export var distance: float = 7.0
@export var color: Color = Color(0.45, 0.7, 1.0)


func _init() -> void:
	cooldown = 0.7


func on_activate(ctx: BFAbilityContext) -> void:
	ctx.play_animation(&"cast", 0.4)
	ctx.play_sound(&"magic")
	var center: Vector3 = ctx.character.global_position + ctx.character.facing * distance * 0.5
	for other: BFCharacter in ctx.get_characters(distance * 0.5, center):
		other.stun(1.2)
		var hit: BFHit = BFHit.make(ctx.character, damage, grants_tags).with_points(damage_points)
		hit.is_projectile = true
		hit.knockback = (ctx.character.facing + Vector3.UP * 0.5) * strength
		other.take_hit(hit)
	ctx.get_vfx().ring(center, color, distance * 0.5)
