@tool
class_name BFDashAbility
extends BFAbility
## Fast dash forward that can hurt what it hits.

@export var seconds: float = 0.25
@export var damage: int = 0


func _init() -> void:
	cooldown = 0.8
	input_action = &"special_alt"


func on_activate(ctx: BFAbilityContext) -> void:
	ctx.character.move_state.dodge_time = seconds
	ctx.character.invulnerable_time = maxf(ctx.character.invulnerable_time, seconds)
	ctx.play_animation(&"roll", seconds)
	ctx.play_sound(&"swing")
	if damage > 0:
		ctx.area_effect(ctx.get_origin() + ctx.character.facing * 1.5, 1.4, damage, grants_tags)
