@tool
class_name BFMovementController
extends RefCounted
## Movement rules. This class is the service interface and the classic implementation.

var gravity: float = 24.0
var acceleration: float = 45.0
var air_control: float = 0.6
var fly_speed_factor: float = 1.3
var double_jump_height: float = 1.4


func move(character: BFCharacter, delta: float) -> void:
	var state: BFMoveState = character.move_state
	state.regrab_time = maxf(state.regrab_time - delta, 0.0)
	match character.mode:
		BFCharacter.Mode.NORMAL:
			_walk(character, state, delta)
		BFCharacter.Mode.FLY:
			_fly(character, delta)
		BFCharacter.Mode.SWIM:
			_swim(character, state, delta)
		BFCharacter.Mode.CLIMB:
			_climb(character, state, delta)
		BFCharacter.Mode.HANG:
			_hang(character, state)
		BFCharacter.Mode.SWING:
			_swing(character, state, delta)
		BFCharacter.Mode.TRAVEL:
			_travel(character, state, delta)
		BFCharacter.Mode.LOCKED:
			character.velocity.x = 0.0
			character.velocity.z = 0.0
			character.velocity.y -= gravity * delta
			character.move_and_slide()
	character.visual.set_facing(character.facing)


## Moves along points without collision, for example through a vent or on a zip line.
func start_travel(character: BFCharacter, path: PackedVector3Array, speed: float, done: Callable = Callable()) -> void:
	character.mode = BFCharacter.Mode.TRAVEL
	character.move_state.travel_path = path.duplicate()
	character.move_state.travel_speed = speed
	character.move_state.travel_done = done


func start_climb(character: BFCharacter, surface: Node3D, size: Vector2) -> void:
	if character.move_state.regrab_time > 0.0:
		return
	character.mode = BFCharacter.Mode.CLIMB
	character.velocity = Vector3.ZERO
	character.move_state.surface = surface
	character.move_state.surface_size = size


func start_swing(character: BFCharacter, pole: Node3D) -> void:
	if character.move_state.regrab_time > 0.0:
		return
	character.mode = BFCharacter.Mode.SWING
	character.move_state.surface = pole
	character.move_state.swing_angle = -0.9
	character.move_state.swing_speed = 3.0


func enter_water(character: BFCharacter, water: Node3D, level: float) -> void:
	character.move_state.water = water
	character.move_state.water_level = level


func exit_water(character: BFCharacter, water: Node3D) -> void:
	if character.move_state.water == water:
		character.move_state.water = null
		if character.mode == BFCharacter.Mode.SWIM:
			character.mode = BFCharacter.Mode.NORMAL


func jump(character: BFCharacter, height: float) -> void:
	character.velocity.y = sqrt(2.0 * gravity * height)
	character.move_state.coyote = 0.0
	character.move_state.jump_buffer = 0.0
	BFAudio.get_default().play_at(&"jump", character.global_position, character.def.voice_pitch)


func _walk(character: BFCharacter, state: BFMoveState, delta: float) -> void:
	var on_floor: bool = character.is_on_floor()
	if on_floor:
		state.coyote = 0.1
		state.jumps_used = 0
	else:
		state.coyote -= delta
	state.jump_buffer = 0.12 if character.intent.is_pressed(&"jump") else state.jump_buffer - delta
	var can_act: bool = character.can_act()
	if can_act and state.jump_buffer > 0.0:
		_try_jump(character, state)

	var speed: float = character.def.run_speed * character.speed_factor
	if character.busy_with != null:
		speed = 0.0
	elif character.carried != null:
		speed *= 0.7
	var wanted: Vector3 = character.intent.move.limit_length() * speed if can_act else Vector3.ZERO
	if state.dodge_time > 0.0:
		state.dodge_time -= delta
		wanted = character.facing * character.def.run_speed * 2.0
	var rate: float = acceleration * (1.0 if on_floor else air_control) * delta
	var flat: Vector3 = Vector3(character.velocity.x, 0.0, character.velocity.z).move_toward(wanted, rate)
	character.velocity.x = flat.x
	character.velocity.z = flat.z
	character.velocity.y -= gravity * delta
	if character.velocity.y < -2.0 and character.intent.is_held(&"jump") and character.has_tag(&"glide"):
		character.velocity.y = maxf(character.velocity.y, -1.8)
	elif not character.intent.is_held(&"jump") and character.velocity.y > 3.0 and character.team == &"hero":
		# Short press, short jump.
		character.velocity.y -= gravity * 1.2 * delta
	if wanted.length_squared() > 0.05 and state.dodge_time <= 0.0:
		character.facing = BFCharacter.turn(character.facing, wanted, 14.0 * delta)
	character.move_and_slide()
	_push_bodies(character)

	if state.water != null and character.global_position.y < state.water_level - character.def.height * 0.55:
		character.mode = BFCharacter.Mode.SWIM
		character.stop_using()
		BFVfx.get_default().sparkle(character.global_position + Vector3.UP * character.def.height, Color(0.6, 0.85, 1.0))
	elif not character.is_on_floor() and character.velocity.y < 0.0 and state.regrab_time <= 0.0 and can_act:
		_try_ledge(character, state)


func _try_jump(character: BFCharacter, state: BFMoveState) -> void:
	if state.coyote > 0.0 and character.busy_with == null:
		jump(character, character.def.jump_height * (2.0 if character.has_tag(&"high_jump") else 1.0))
		return
	if not character.intent.is_pressed(&"jump"):
		return
	if character.is_on_wall_only() and character.has_tag(&"wall_jump"):
		var normal: Vector3 = character.get_wall_normal()
		jump(character, character.def.jump_height)
		character.velocity += normal * 6.0
		character.facing = Vector3(normal.x, 0.0, normal.z).normalized()
	elif character.has_tag(&"fly"):
		character.mode = BFCharacter.Mode.FLY
	elif state.jumps_used == 0 and character.has_tag(&"double_jump"):
		state.jumps_used = 1
		jump(character, double_jump_height)
		character.play_action(&"flip", 0.35)


func _fly(character: BFCharacter, delta: float) -> void:
	var speed: float = character.def.run_speed * fly_speed_factor * character.speed_factor
	var wanted: Vector3 = character.intent.move.limit_length() * speed
	if character.intent.climb != 0.0:
		wanted.y = speed * 0.7 * character.intent.climb
	elif character.intent.is_held(&"jump"):
		wanted.y = speed * 0.7
	elif character.intent.is_held(&"special") and character.busy_with == null:
		wanted.y = -speed * 0.7
	character.velocity = character.velocity.move_toward(wanted, acceleration * 0.6 * delta)
	_turn(character, wanted, delta)
	character.move_and_slide()
	if character.is_on_floor() and wanted.y <= 0.0:
		character.mode = BFCharacter.Mode.NORMAL


func _swim(character: BFCharacter, state: BFMoveState, delta: float) -> void:
	if state.water == null:
		character.mode = BFCharacter.Mode.NORMAL
		return
	var speed: float = character.def.run_speed * (0.9 if character.has_tag(&"swim") else 0.55)
	var wanted: Vector3 = character.intent.move.limit_length() * speed
	var surface: float = state.water_level - character.def.height * 0.6
	var is_diving: bool = character.has_tag(&"dive") and character.intent.is_held(&"special")
	if is_diving:
		wanted.y = -speed
	elif character.has_tag(&"dive") and character.intent.is_held(&"special_alt"):
		wanted.y = 0.0
	else:
		wanted.y = clampf((surface - character.global_position.y) * 4.0, -3.0, 3.0)
	character.velocity = character.velocity.move_toward(wanted, acceleration * 0.5 * delta)
	_turn(character, wanted, delta)
	character.move_and_slide()
	if character.intent.is_pressed(&"jump") and character.global_position.y > surface - 0.25:
		character.mode = BFCharacter.Mode.NORMAL
		jump(character, character.def.jump_height * 0.8)
	elif character.is_on_floor() and character.global_position.y > state.water_level - character.def.height * 0.5:
		character.mode = BFCharacter.Mode.NORMAL


func _climb(character: BFCharacter, state: BFMoveState, delta: float) -> void:
	if not is_instance_valid(state.surface):
		character.mode = BFCharacter.Mode.NORMAL
		return
	var frame: Transform3D = state.surface.global_transform.orthonormalized()
	var local: Vector3 = frame.affine_inverse() * character.global_position
	var speed: float = character.def.run_speed * 0.55
	# Moving towards the wall climbs up; away climbs down.
	var into_wall: float = -(frame.basis.inverse() * character.intent.move).z
	var sideways: float = (frame.basis.inverse() * character.intent.move).x
	local.y += into_wall * speed * delta
	local.x = clampf(local.x + sideways * speed * delta, -state.surface_size.x * 0.5, state.surface_size.x * 0.5)
	local.z = character.def.radius + 0.05
	character.velocity = Vector3(0.0, into_wall * speed, 0.0)
	character.facing = -frame.basis.z
	if character.intent.is_pressed(&"jump"):
		character.mode = BFCharacter.Mode.NORMAL
		state.regrab_time = 0.4
		jump(character, character.def.jump_height * 0.7)
		character.velocity += frame.basis.z * 5.0
		return
	if local.y > state.surface_size.y:
		# Step onto the top.
		character.global_position = frame * Vector3(local.x, state.surface_size.y + 0.1, -character.def.radius - 0.35)
		character.mode = BFCharacter.Mode.NORMAL
		character.velocity = Vector3.ZERO
		state.regrab_time = 0.5
		return
	if local.y < 0.0:
		local.y = 0.0
		if into_wall < 0.0:
			character.mode = BFCharacter.Mode.NORMAL
			state.regrab_time = 0.3
	character.global_position = frame * local


func _try_ledge(character: BFCharacter, state: BFMoveState) -> void:
	if not character.is_on_wall() or character.team != &"hero" or character.def.height > 3.0:
		return
	var direction: Vector3 = -character.get_wall_normal()
	direction.y = 0.0
	if direction.length_squared() < 0.5 or character.intent.move.dot(direction) < 0.3:
		return
	direction = direction.normalized()
	var top: Vector3 = character.global_position + direction * (character.def.radius + 0.3) + Vector3.UP * (character.def.height + 0.35)
	var space: PhysicsDirectSpaceState3D = character.get_world_3d().direct_space_state
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(top, top + Vector3.DOWN * 0.8, BF.LAYER_WORLD)
	var found: Dictionary = space.intersect_ray(query)
	if found.is_empty() or (found["normal"] as Vector3).y < 0.8:
		return
	var point: Vector3 = found["position"]
	character.mode = BFCharacter.Mode.HANG
	character.velocity = Vector3.ZERO
	character.facing = direction
	character.global_position.y = point.y - character.def.height * 0.95
	state.ledge_point = point


func _hang(character: BFCharacter, state: BFMoveState) -> void:
	if character.intent.is_pressed(&"jump") or character.intent.move.dot(character.facing) > 0.6:
		character.play_action(&"climb_up", 0.25)
		start_travel(character, PackedVector3Array([
			Vector3(character.global_position.x, state.ledge_point.y + 0.05, character.global_position.z),
			state.ledge_point + Vector3.UP * 0.05,
		]), 9.0)
	elif character.intent.move.dot(character.facing) < -0.6:
		character.mode = BFCharacter.Mode.NORMAL
		state.regrab_time = 0.4


func _swing(character: BFCharacter, state: BFMoveState, delta: float) -> void:
	if not is_instance_valid(state.surface):
		character.mode = BFCharacter.Mode.NORMAL
		return
	var length: float = character.def.height * 1.1
	state.swing_speed -= sin(state.swing_angle) * gravity / length * 0.5 * delta
	state.swing_speed = clampf(state.swing_speed, -4.5, 4.5)
	state.swing_angle += state.swing_speed * delta
	var pivot: Vector3 = state.surface.global_position
	var forward: Vector3 = state.surface.global_basis.z.normalized()
	if character.intent.move.dot(forward) < -0.5:
		forward = -forward
	character.global_position = pivot + (forward * sin(state.swing_angle) + Vector3.DOWN * cos(state.swing_angle)) * length
	character.facing = Vector3(forward.x, 0.0, forward.z).normalized()
	if character.intent.is_pressed(&"jump"):
		character.mode = BFCharacter.Mode.NORMAL
		state.regrab_time = 0.6
		jump(character, character.def.jump_height * 1.2)
		character.velocity += character.facing * 8.0


func _travel(character: BFCharacter, state: BFMoveState, delta: float) -> void:
	var step: float = state.travel_speed * delta
	while step > 0.0 and not state.travel_path.is_empty():
		var target: Vector3 = state.travel_path[0]
		var distance: float = character.global_position.distance_to(target)
		if distance > step:
			character.face_towards(target)
			character.global_position = character.global_position.move_toward(target, step)
			return
		character.global_position = target
		state.travel_path.remove_at(0)
		step -= distance
	if state.travel_path.is_empty():
		character.mode = BFCharacter.Mode.NORMAL
		character.velocity = Vector3.ZERO
		if state.travel_done.is_valid():
			state.travel_done.call()


func _turn(character: BFCharacter, wanted: Vector3, delta: float) -> void:
	var flat: Vector3 = Vector3(wanted.x, 0.0, wanted.z)
	if flat.length_squared() > 0.05:
		character.facing = BFCharacter.turn(character.facing, flat, 8.0 * delta)


func _push_bodies(character: BFCharacter) -> void:
	for index: int in character.get_slide_collision_count():
		var collision: KinematicCollision3D = character.get_slide_collision(index)
		var body: RigidBody3D = collision.get_collider() as RigidBody3D
		if body != null and not body.freeze:
			body.apply_impulse(-collision.get_normal() * 0.6, collision.get_position() - body.global_position)
