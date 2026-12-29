@tool
class_name BFEnemyBehavior
extends RefCounted
## Decides what an enemy does. Extend it, override [method think] and register the script in "enemy_behaviors".

var brain: BFEnemyBrain
var character: BFCharacter:
	get:
		return brain.character
var def: BFEnemyDef:
	get:
		return brain.def
var target: BFCharacter:
	get:
		return brain.target

## Seconds until the next attack.
var pause: float = 0.6
## Seconds of warning that are left before a blow, -1 when there is none.
var windup: float = -1.0

var _patrol_index: int = 0
var _wait: float = 0.0
var _stuck: float = 0.0
var _side: float = 1.0 if randf() < 0.5 else -1.0


## Called once when the enemy is in the level.
func setup() -> void:
	pass


## Called every physics frame while the enemy can act. Write into character.intent, or use the helpers below.
func think(_delta: float) -> void:
	pass


## The enemy sees somebody for the first time.
func noticed() -> void:
	character.play_action(&"scared", 0.3)
	BFVfx.get_default().sparkle(character.global_position + Vector3.UP * (character.def.height + 0.4), Color("ffd23c"), 5)


## The enemy was hit hard, frozen or lifted. Unfinished attacks end here.
func interrupted() -> void:
	windup = -1.0
	BFEnemySystem.get_default().end_turn(brain)


# --- Helpers -----------------------------------------------------------------------------------

func get_gap() -> float:
	var offset: Vector3 = target.global_position - character.global_position
	return Vector2(offset.x, offset.z).length() - character.def.radius - target.def.radius


## Walks towards a point. Returns true when it is reached.
func walk_to(point: Vector3, near: float, delta: float, pace: float = 1.0) -> bool:
	var offset: Vector3 = (point - character.global_position) * Vector3(1.0, 0.0, 1.0)
	if offset.length() <= near:
		_stuck = 0.0
		return true
	var direction: Vector3 = offset.normalized()
	if not _has_floor(direction) and point.y > character.global_position.y - 1.0:
		_stuck += delta
		return false
	if character.is_on_wall() and character.is_on_floor():
		_stuck += delta
		direction = (direction + direction.rotated(Vector3.UP, PI * 0.5 * _side)).normalized()
		character.intent.set_held(&"jump", fmod(_stuck, 0.8) < 0.3)
		if _stuck > 1.5:
			_side = -_side
			_stuck = 0.0
	character.intent.move = direction * pace
	return false


## False at the edge of a cliff.
func _has_floor(direction: Vector3) -> bool:
	if character.mode != BFCharacter.Mode.NORMAL or not character.is_on_floor():
		return true
	var ahead: Vector3 = character.global_position + direction * (character.def.radius + 0.5) + Vector3.UP * 0.5
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(ahead, ahead + Vector3.DOWN * 3.5, BF.LAYER_WORLD | BF.LAYER_OBJECTS)
	return not character.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func look_at_target() -> void:
	character.face_towards(target.global_position)


## Walks along the patrol, or strolls around its place.
func idle(delta: float) -> void:
	_wait -= delta
	if not brain.patrol.is_empty():
		if walk_to(brain.patrol[_patrol_index], 0.4, delta, 0.45):
			if _wait <= -0.1:
				_wait = 1.0
			elif _wait <= 0.0:
				_patrol_index = (_patrol_index + 1) % brain.patrol.size()
				_wait = -1.0
		return
	if character.global_position.distance_to(brain.home) > 3.0:
		walk_to(brain.home, 0.5, delta, 0.6)


## Moves sideways around the target while others attack.
func circle(delta: float, distance: float) -> void:
	look_at_target()
	var away: Vector3 = (character.global_position - target.global_position) * Vector3(1.0, 0.0, 1.0)
	if away.length_squared() < 0.01:
		away = Vector3.BACK
	var goal: Vector3 = target.global_position + away.normalized().rotated(Vector3.UP, 0.5 * _side) * (distance + character.def.radius)
	walk_to(goal, 0.3, delta, 0.5)
	if randf() < delta * 0.3:
		_side = -_side


## Shows that an attack is coming.
func warn(seconds: float = def.windup) -> void:
	windup = seconds
	BFVfx.get_default().ring(character.global_position, Color("ff4030"), character.def.radius + 0.4, maxf(seconds, 0.1))
	character.play_action(&"windup", seconds + 0.1)


## Counts the warning down. Returns true at the moment of the attack.
func is_ready_to_strike(delta: float) -> bool:
	if windup < 0.0:
		return false
	windup -= delta
	return windup < 0.0


func strike() -> void:
	character.intent.set_held(&"attack", true)


## Uses the first ability of the figure, or a simple shot.
func shoot(at: Vector3) -> void:
	character.face_towards(at)
	for ability: BFAbility in character.abilities:
		if ability.activation == BFAbility.Activation.PRESS and character.use_ability(ability):
			return
	var shot: BFProjectile = BFProjectile.new()
	shot.speed = def.shot_speed
	shot.color = def.shot_color
	shot.damage = character.def.melee_damage
	shot.damage_points = character.def.melee_points
	character.play_action(&"shoot", 0.3)
	var origin: Vector3 = character.get_context().get_origin()
	character.get_context().spawn_projectile(shot, (at - origin).normalized())
	BFAudio.get_default().play_at(&"shoot", origin, 0.9)


func can_see_target() -> bool:
	var from: Vector3 = character.get_context().get_origin()
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, target.hurtbox.get_center(), BF.LAYER_WORLD)
	return character.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
