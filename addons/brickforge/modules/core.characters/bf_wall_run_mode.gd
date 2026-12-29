@tool
class_name BFWallRunMode
extends BFMoveMode
## Runs along a wall while jump is held in the air. Letting go jumps off.

@export_range(0.2, 5.0, 0.1) var seconds: float = 1.4
@export_range(0.5, 3.0, 0.1) var speed_factor: float = 1.5
## Height of the jump away from the wall.
@export_range(0.0, 4.0, 0.1) var jump_off: float = 1.2

var _left: float = 0.0
var _wait: float = 0.0
var _normal: Vector3
var _along: Vector3


func _init() -> void:
	id = &"wall_run"
	display_name = "Wall Run"


func can_start(ctx: BFAbilityContext) -> bool:
	var character: BFCharacter = ctx.character
	if character.is_on_floor():
		_wait = 0.0
		return false
	if _wait > 0.0:
		_wait -= character.get_physics_process_delta_time()
		return false
	if not character.is_on_wall() or not character.intent.is_held(&"jump"):
		return false
	_normal = character.get_wall_normal()
	_normal.y = 0.0
	if _normal.length_squared() < 0.5:
		return false
	_normal = _normal.normalized()
	_along = character.facing.slide(_normal)
	# Straight towards the wall is climbing, not running.
	return _along.length() > 0.35


func on_enter(ctx: BFAbilityContext) -> void:
	_left = seconds
	_along = _along.normalized()
	ctx.character.facing = _along
	ctx.play_sound(&"swing")


func on_move(ctx: BFAbilityContext, delta: float) -> bool:
	var character: BFCharacter = ctx.character
	_left -= delta
	if not character.intent.is_held(&"jump"):
		character.velocity = _along * character.def.run_speed + _normal * 5.0
		(BF.service(&"movement") as BFMovementController).jump(character, jump_off)
		return false
	character.velocity = _along * character.def.run_speed * speed_factor * character.speed_factor - _normal * 2.0
	# Rises a little at first and sinks at the end.
	character.velocity.y = lerpf(-2.5, 1.5, clampf(_left / seconds, 0.0, 1.0))
	character.move_and_slide()
	return _left > 0.0 and character.is_on_wall() and not character.is_on_floor()


func on_exit(_ctx: BFAbilityContext) -> void:
	_wait = 0.4
