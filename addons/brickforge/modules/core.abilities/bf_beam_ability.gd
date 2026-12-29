@tool
class_name BFBeamAbility
extends BFAbility
## Continuous beam: laser, heat, ice or magic. Hold the button to keep it on a target.

@export var damage: int = 1
## Exact damage when the game counts health in numbers. 0 converts the damage above.
@export_range(0, 1000000) var damage_points: int = 0
@export_range(0.05, 1.0, 0.05) var tick_seconds: float = 0.2
@export var distance: float = 12.0
@export var color: Color = Color(1.0, 0.25, 0.2)
@export var width: float = 0.07
@export var sound: StringName = &"beam"

var _wait: float = 0.0


func _init() -> void:
	activation = Activation.HOLD


func on_activate(ctx: BFAbilityContext) -> void:
	_wait = 0.0
	ctx.play_sound(sound)


func on_hold(ctx: BFAbilityContext, delta: float) -> void:
	var target: BFHurtbox = ctx.get_aim_target(distance, grants_tags)
	if target != null:
		ctx.character.face_towards(target.get_center())
	var from: Vector3 = ctx.get_origin() + ctx.character.facing * 0.4
	var to: Vector3 = target.get_center() if target != null else from + ctx.character.facing * distance
	if target == null:
		to = ctx.stop_at_wall(from, to)
	ctx.get_vfx().beam(from, to, color, 0.05, width)
	ctx.play_animation(&"shoot", 0.12)
	_wait -= delta
	if _wait <= 0.0:
		_wait = tick_seconds
		ctx.get_vfx().sparkle(to, color, 3)
		if target != null:
			var hit: BFHit = BFHit.make(ctx.character, damage, grants_tags).with_points(damage_points)
			hit.position = to
			hit.is_projectile = true
			target.receive(hit)


func preview(stage: Node3D, height: float) -> void:
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(width, width, 5.0)
	var node: MeshInstance3D = BFShape.mesh(box, color, Vector3(-0.35, height, 2.9), true)
	stage.add_child(node)
	var tween: Tween = node.create_tween()
	tween.tween_interval(0.6)
	tween.tween_callback(node.queue_free)


func get_preview_animation() -> StringName:
	return &"shoot"
