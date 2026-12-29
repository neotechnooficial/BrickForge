@tool
class_name BFBlastAbility
extends BFAbility
## Hits everything around the character: ground pound, shock wave or magic burst.

@export var damage: int = 2
## Exact damage when the game counts health in numbers. 0 converts the damage above.
@export_range(0, 1000000) var damage_points: int = 0
@export var radius: float = 3.0
@export var knockback: float = 7.0
@export_range(0.0, 5.0, 0.1) var stun_seconds: float = 1.0
@export var color: Color = Color(1.0, 0.8, 0.3)
## Moves this far in front of the character.
@export var forward: float = 0.0
@export var animation: StringName = &"slam"


func _init() -> void:
	cooldown = 1.0


func on_activate(ctx: BFAbilityContext) -> void:
	var center: Vector3 = ctx.character.global_position + ctx.character.facing * forward
	ctx.play_animation(animation, 0.45)
	ctx.area_effect(center + Vector3.UP * 0.5, radius, damage, grants_tags, damage_points)
	for other: BFCharacter in ctx.get_characters(radius, center):
		other.velocity += (other.global_position - center).normalized() * knockback + Vector3.UP * 3.0
		other.stun(stun_seconds)
	ctx.get_vfx().ring(center, color, radius)
	ctx.play_sound(&"slam")
	ctx.shake_camera(0.25)


func get_preview_animation() -> StringName:
	return animation
