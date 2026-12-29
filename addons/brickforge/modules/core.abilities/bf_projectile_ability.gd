@tool
class_name BFProjectileAbility
extends BFAbility
## Shoots or throws something. Works for lasers, fire balls, arrows and bombs.

@export var damage: int = 1
## Exact damage when the game counts health in numbers. 0 converts the damage above.
@export_range(0, 1000000) var damage_points: int = 0
@export var speed: float = 18.0
## 0 flies straight. Bombs use about 1.
@export var gravity_scale: float = 0.0
## Above 0 the projectile explodes.
@export var blast_radius: float = 0.0
@export var color: Color = Color(1.0, 0.3, 0.2)
@export var size: float = 0.14
@export var sound: StringName = &"shoot"


func _init() -> void:
	cooldown = 0.35


func on_activate(ctx: BFAbilityContext) -> void:
	var projectile: BFProjectile = BFProjectile.new()
	projectile.damage = damage
	projectile.damage_points = damage_points
	projectile.speed = speed
	projectile.gravity_scale = gravity_scale
	projectile.blast_radius = blast_radius
	projectile.color = color
	projectile.size = size
	projectile.tags = grants_tags.duplicate()
	var target: BFHurtbox = ctx.get_aim_target(14.0, grants_tags)
	var aim: Vector3 = (target.get_center() - ctx.get_origin()) if target != null else ctx.character.facing * 5.0
	if gravity_scale > 0.0:
		# Choose the upward speed that lands on the target.
		var flat: Vector3 = Vector3(aim.x, 0.0, aim.z)
		var seconds: float = maxf(flat.length() / speed, 0.25)
		var lift: float = aim.y / seconds + 0.5 * BFProjectile.GRAVITY * gravity_scale * seconds
		ctx.spawn_projectile(projectile)
		projectile.velocity = flat / seconds + Vector3.UP * lift
	else:
		ctx.spawn_projectile(projectile, aim.normalized())
	ctx.play_animation(&"shoot", 0.3)
	ctx.play_sound(sound)


func preview(stage: Node3D, height: float) -> void:
	preview_shot(stage, height, color, size, gravity_scale)


func get_preview_animation() -> StringName:
	return &"shoot"
