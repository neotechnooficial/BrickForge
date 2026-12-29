@tool
class_name BFVehicle
extends BFInteractable
## A vehicle that characters drive. Special gets in. "leave_vehicle" gets out, and so does special close to the ground.
## Attack shoots, the second special boosts.

@export var vehicle: StringName = &""
@export var can_leave: bool = true
## Comes back to its place some time after it was destroyed.
@export_range(0.0, 60.0, 0.5) var respawn_seconds: float = 4.0

var def: BFVehicleDef
var body: CharacterBody3D
var visual: BFVehicleVisual
var hurtbox: BFHurtbox
var motion: BFVehicleMotion
var driver: BFCharacter
## Everybody inside, the driver first. Riders without a seat are hidden.
var riders: Array[BFCharacter] = []
## Direction of the front.
var heading: Vector3 = Vector3.FORWARD
var speed: float = 0.0
var turning: float = 0.0
var climbing: float = 0.0
var boost_left: float = 0.0
var boost_wait: float = 0.0
## In half hearts, or in points when the game counts health in numbers.
var health: int = 8
var rail: BFVehicleRail
var home: Transform3D
var clock: float = 0.0
var is_wrecked: bool = false

var _cooldowns: Dictionary[int, float] = {}
var _next_muzzle: Dictionary[int, int] = {}
var _no_harm: float = 0.0
var _ram_wait: float = 0.0
var _engine_wait: float = 0.0
var _safe_place: Transform3D
var _safe_wait: float = 0.0
var _special_wait: float = 0.0
var _shape: CollisionShape3D = CollisionShape3D.new()


func _ready() -> void:
	home = global_transform
	body = CharacterBody3D.new()
	body.top_level = true
	body.collision_layer = BF.LAYER_VEHICLES
	body.collision_mask = BF.LAYER_WORLD | BF.LAYER_OBJECTS | BF.LAYER_VEHICLES
	body.floor_max_angle = deg_to_rad(55.0)
	body.floor_snap_length = 0.35
	body.add_child(_shape)
	add_child(body)
	body.global_transform = global_transform.orthonormalized()
	hurtbox = BFHurtbox.attach(body, Vector3.ONE, take_hit)
	heading = global_basis.z.normalized()
	_safe_place = body.global_transform
	change_into(vehicle)


## Uses another definition and keeps riders, place and damage. Used by transforming vehicles.
func change_into(id: StringName) -> bool:
	var definition: BFVehicleDef = BF.api.content.get_item(&"vehicles", id) as BFVehicleDef
	var script: GDScript = BF.api.registry.get_entry(&"vehicle_types", definition.type) if definition != null else null
	if script == null:
		if not id.is_empty():
			BFLog.warn(&"vehicles", "'%s' is no vehicle, or its type is not known." % id)
		return false
	var share: float = float(health) / get_max_health() if def != null else 1.0
	def = definition
	vehicle = id
	motion = script.new()
	health = maxi(roundi(get_max_health() * share), 1)
	_cooldowns.clear()
	if visual != null:
		visual.queue_free()
	visual = BFVehicleVisual.create(def)
	body.add_child(visual)
	var box: AABB = def.get_bounds()
	hurtbox.size = box.size
	hurtbox.position = Vector3(box.get_center().x, box.position.y, box.get_center().z)
	# A lying capsule drives over plates and small steps.
	var capsule: CapsuleShape3D = CapsuleShape3D.new()
	capsule.radius = clampf(minf(box.size.x, box.size.y) * 0.5, 0.25, 3.0)
	capsule.height = maxf(box.size.z, capsule.radius * 2.0)
	_shape.shape = capsule
	_shape.basis = Basis(Vector3.RIGHT, PI * 0.5)
	_shape.position = Vector3(box.get_center().x, box.position.y + capsule.radius, box.get_center().z)
	radius = maxf(box.size.x, box.size.z) * 0.5 + 0.8
	for index: int in riders.size():
		_seat(riders[index], index)
	return true


func get_use_point(_character: BFCharacter) -> Vector3:
	return body.global_position if body != null else global_position


func can_use(character: BFCharacter) -> bool:
	if def == null or is_wrecked or not super(character) or character.mode == BFCharacter.Mode.SEATED:
		return false
	return character.get_player() != null and (driver == null or driver.get_player() == null or _count_seated() < def.seats)


func _on_begin(character: BFCharacter) -> void:
	character.stop_using()
	board(character)


func _count_seated() -> int:
	var count: int = 0
	for rider: BFCharacter in riders:
		count += int(rider.get_player() != null)
	return count


## Seats a character. A player takes the wheel from a partner.
func board(character: BFCharacter) -> void:
	if character in riders or def == null:
		return
	if driver == null or (driver.get_player() == null and character.get_player() != null):
		riders.insert(0, character)
		driver = character
	else:
		riders.append(character)
	character.mode = BFCharacter.Mode.SEATED
	character.riding = self
	character.velocity = Vector3.ZERO
	character.hurtbox.is_active = false
	character.collision_layer = 0
	for index: int in riders.size():
		_seat(riders[index], index)
	hurtbox.team = driver.team
	_special_wait = 0.35
	activate(character)
	send(&"entered", {&"character": character})
	BF.api.events.emit(&"vehicle_entered", {&"vehicle": self, &"character": character})
	BFAudio.get_default().play_at(&"switch", body.global_position)
	if character.get_player() != null:
		_update_camera()
		_take_partners(character)


## Partners without a player ride along, visible while there are seats.
func _take_partners(leader: BFCharacter) -> void:
	if level == null:
		return
	for member: BFCharacter in level.get_party():
		if member != leader and member.get_player() == null and member.is_alive() and member.riding == null and member.team == leader.team:
			board(member)


func _seat(character: BFCharacter, index: int) -> void:
	character.visual.visible = not def.hides_riders and index < def.seats
	character.reach_bonus = radius


## [param everywhere] also lets riders out in the air.
func leave(character: BFCharacter, everywhere: bool = false) -> bool:
	if character not in riders or (not everywhere and not motion.can_land(self)):
		return false
	var was_player: bool = character.get_player() != null
	riders.erase(character)
	if character == driver:
		driver = riders[0] if not riders.is_empty() else null
	character.riding = null
	character.reach_bonus = 0.0
	# The button that got out must not get in again.
	character.intent.finish_frame()
	character.visual.visible = character.is_alive()
	character.hurtbox.is_active = character.is_alive()
	character.collision_layer = BF.LAYER_CHARACTERS if character.is_alive() else 0
	if character.is_alive():
		character.mode = BFCharacter.Mode.NORMAL
		character.global_position = _find_exit(riders.size())
		character.velocity = Vector3.ZERO
		character.safe_position = character.global_position
	send(&"left", {&"character": character})
	BF.api.events.emit(&"vehicle_left", {&"vehicle": self, &"character": character})
	if was_player and riders.all(func(rider: BFCharacter) -> bool: return rider.get_player() == null):
		for rider: BFCharacter in riders.duplicate():
			leave(rider, true)
	for index: int in riders.size():
		_seat(riders[index], index)
	if riders.is_empty():
		hurtbox.team = &""
	_update_camera()
	return true


## True when riders can get out right now.
func can_get_out() -> bool:
	return can_leave and not is_wrecked and motion.can_land(self)


## A free place next to the vehicle.
func _find_exit(number: int) -> Vector3:
	var box: AABB = def.get_bounds()
	var middle: Vector3 = body.global_position + Vector3.UP * 0.8
	var space: PhysicsDirectSpaceState3D = body.get_world_3d().direct_space_state
	var side: float = box.size.x * 0.5 + 0.6
	var ahead: float = box.size.z * 0.5 + 0.7
	for offset: Vector3 in [Vector3(side, 0, 0.8 * number), Vector3(-side, 0, 0.8 * number), Vector3(0, 0, -ahead), Vector3(0, 0, ahead)] as Array[Vector3]:
		var goal: Vector3 = middle + body.global_basis * offset
		var wall: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(middle, goal + (goal - middle).normalized() * 0.4, BF.LAYER_WORLD | BF.LAYER_OBJECTS)
		if not space.intersect_ray(wall).is_empty():
			continue
		var down: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(goal, goal + Vector3.DOWN * 3.5, BF.LAYER_WORLD | BF.LAYER_OBJECTS))
		if not down.is_empty():
			return (down["position"] as Vector3) + Vector3.UP * 0.05
	return body.global_position + Vector3.UP * (box.end.y + 0.1)


## Called when a rider presses the swap button.
func on_swap(character: BFCharacter) -> void:
	if character == driver and not def.alternate.is_empty() and change_into(def.alternate):
		BFVfx.get_default().sparkle(body.global_position + Vector3.UP, Color.WHITE, 30)
		BFAudio.get_default().play_at(&"swap", body.global_position)


func _physics_process(unscaled_delta: float) -> void:
	if def == null or is_wrecked or Engine.is_editor_hint():
		return
	var delta: float = BF.api.time.scaled_delta(driver.time_group if driver != null else &"characters", unscaled_delta)
	if delta <= 0.0:
		return
	clock += delta
	_count_down(delta)
	for rider: BFCharacter in riders.duplicate():
		if not rider.is_alive():
			leave(rider, true)
	var intent: BFIntent = driver.intent if driver != null and driver.stun_time <= 0.0 else BFIntent.new()
	turning = move_toward(turning, 0.0, 4.0 * delta)
	climbing = move_toward(climbing, 0.0, 3.0 * delta)
	if driver != null:
		_use_buttons(intent)
	if is_wrecked:
		return
	if is_instance_valid(rail):
		rail.move(self, intent, delta)
	else:
		motion.move(self, intent, delta)
	if is_wrecked:
		return
	body.global_basis = Basis.looking_at(-heading, Vector3.UP) if absf(heading.y) < 0.99 else body.global_basis
	global_transform = body.global_transform
	if driver != null and driver.get_player() != null and _had_others != _has_others():
		_update_camera()
	_ram(delta)
	_place_riders()
	visual.animate(speed, turning, climbing, body.is_on_floor(), delta)
	_play_engine(delta)
	if body.global_position.y < (level.get_kill_height() if level != null else -INF):
		wreck()
	elif body.is_on_floor() or def.can_fly():
		_safe_wait += delta
		if _safe_wait > 1.0:
			_safe_wait = 0.0
			_safe_place = body.global_transform


func _count_down(delta: float) -> void:
	_no_harm = maxf(_no_harm - delta, 0.0)
	_ram_wait = maxf(_ram_wait - delta, 0.0)
	_special_wait = maxf(_special_wait - delta, 0.0)
	boost_left = maxf(boost_left - delta, 0.0)
	boost_wait = maxf(boost_wait - delta, 0.0)
	for index: int in _cooldowns:
		_cooldowns[index] = maxf(_cooldowns[index] - delta, 0.0)
	visual.visible = _no_harm <= 0.0 or fmod(clock, 0.16) < 0.1


func _use_buttons(intent: BFIntent) -> void:
	if intent.is_held(&"attack"):
		fire()
	if intent.is_pressed(&"special_alt") and boost_wait <= 0.0 and def.boost_seconds > 0.0:
		boost_left = def.boost_seconds
		boost_wait = def.boost_seconds + def.boost_cooldown
		BFAudio.get_default().play_at(&"engine", body.global_position, 1.8)
	if boost_left > 0.0:
		BFVfx.get_default().sparkle(visual.get_socket(&"exhaust").origin if def.model != null and def.model.sockets.has(&"exhaust") else body.global_position - heading * def.get_bounds().size.z * 0.5 + Vector3.UP * 0.5, Color(1.0, 0.6, 0.2), 2)
	if not can_leave or _special_wait > 0.0:
		return
	for rider: BFCharacter in riders.duplicate():
		if rider.get_player() == null or not (rider.intent.is_pressed(&"special") or rider.intent.is_pressed(&"leave_vehicle")):
			continue
		if leave(rider):
			return
		if rider.intent.is_pressed(&"leave_vehicle"):
			BFAudio.get_default().play(&"denied")


## Shoots with the best weapon for the target in front.
func fire() -> void:
	if def.weapons.is_empty() or driver == null:
		return
	var chosen: int = -1
	var target: BFHurtbox = null
	var best_score: float = INF
	for index: int in def.weapons.size():
		var weapon: BFVehicleWeapon = def.weapons[index]
		var tags: Array[StringName] = weapon.tags.duplicate()
		if tags.is_empty():
			tags.append(&"blast")
		var found: BFHurtbox = driver.get_context().get_aim_target(weapon.range_in_meters, tags)
		if found == null:
			continue
		# Enemies come first, then whatever is closest.
		var score: float = found.distance_to(driver.global_position) * (0.4 if found.is_priority_target else 1.0)
		if score < best_score:
			best_score = score
			chosen = index
			target = found
	chosen = maxi(chosen, 0)
	if _cooldowns.get(chosen, 0.0) > 0.0:
		return
	var weapon: BFVehicleWeapon = def.weapons[chosen]
	_cooldowns[chosen] = weapon.cooldown
	var shot: BFProjectile = BFProjectile.new()
	shot.source = driver
	shot.damage = weapon.damage
	shot.damage_points = weapon.damage_points
	shot.speed = weapon.speed
	shot.blast_radius = weapon.blast_radius
	shot.color = weapon.color
	shot.size = weapon.size
	shot.tags = weapon.tags.duplicate()
	shot.max_seconds = weapon.range_in_meters / maxf(weapon.speed, 1.0)
	if weapon.is_homing:
		shot.homing_target = target
	var muzzle: Vector3 = visual.get_socket(&"front").origin
	if not weapon.muzzles.is_empty():
		var turn: int = _next_muzzle.get(chosen, 0)
		_next_muzzle[chosen] = (turn + 1) % weapon.muzzles.size()
		muzzle = visual.get_socket(weapon.muzzles[turn]).origin
	var direction: Vector3 = (target.get_center() - muzzle).normalized() if target != null else heading
	shot.velocity = direction * weapon.speed + body.velocity * 0.5
	get_parent().add_child(shot)
	shot.global_position = muzzle + direction * 0.4
	BFAudio.get_default().play_at(weapon.sound, muzzle)


## Fast vehicles break things in their way.
func _ram(_delta: float) -> void:
	if _ram_wait > 0.0 or def.ram_damage <= 0 or absf(speed) < def.max_speed * 0.35 or driver == null:
		return
	var box: AABB = def.get_bounds()
	var front: Vector3 = body.global_position + heading * signf(speed) * box.size.z * 0.5 + Vector3.UP * box.size.y * 0.4
	var reach: float = maxf(box.size.x * 0.5, 0.6)
	for other: BFHurtbox in BFHurtbox.get_all(self):
		if other == hurtbox or not other.can_be_hurt_by(driver) or other.distance_to(front) > reach:
			continue
		var hit: BFHit = BFHit.make(driver, def.ram_damage, [&"melee", &"ram"] as Array[StringName]).with_points(def.ram_points)
		hit.position = front
		hit.knockback = heading * 9.0 + Vector3.UP * 4.0
		hit.is_heavy = true
		other.receive(hit)
		_ram_wait = 0.25


func _place_riders() -> void:
	for index: int in riders.size():
		var seat: Transform3D = visual.get_socket(BFVehicleDef.get_seat_name(mini(index, def.seats - 1)))
		var rider: BFCharacter = riders[index]
		# The seat is where the figure sits; its feet are half a meter lower.
		rider.global_position = seat.origin - Vector3.UP * 0.6 * (rider.def.height / 1.9)
		rider.velocity = Vector3.ZERO
		rider.facing = Vector3(heading.x, 0.0, heading.z).normalized()
		rider.visual.set_facing(rider.facing)


func _play_engine(delta: float) -> void:
	_engine_wait -= delta
	if driver == null or def.engine_sound.is_empty() or _engine_wait > 0.0:
		return
	_engine_wait = 0.24
	BFAudio.get_default().play_at(def.engine_sound, body.global_position, def.engine_pitch * (0.8 + 0.7 * absf(speed) / def.max_speed))


func take_hit(hit: BFHit) -> void:
	if is_wrecked or _no_harm > 0.0 or not is_enabled:
		return
	for tag: StringName in hit.tags:
		if tag in def.immunities:
			return
	if BF.api.events.emit(&"vehicle_damaged", {&"vehicle": self, &"hit": hit}).is_cancelled():
		return
	health = maxi(health - BFHealthModel.get_default().get_vehicle_damage(self, hit), 0)
	body.velocity += hit.knockback * 0.3
	BFAudio.get_default().play_at(&"hit", body.global_position, 0.8)
	BFVfx.get_default().brick_burst(body.global_position + Vector3.UP, _get_colors(), 2)
	if health <= 0:
		wreck()
	elif driver != null and driver.team == &"hero":
		_no_harm = 0.8


func _get_colors() -> Array[Color]:
	if def.has_bricks():
		return def.model.get_main_colors()
	return [Color("8a93a0"), Color("c0c6d0")]


## Falls apart. Riders get out, or the vehicle returns when they may not leave it.
func wreck() -> void:
	if is_wrecked:
		return
	is_wrecked = true
	var place: Transform3D = body.global_transform
	if def.has_bricks():
		BFVfx.get_default().prop_burst(def.model, place)
	else:
		BFVfx.get_default().brick_burst(place.origin + Vector3.UP, _get_colors(), 16)
	BFVfx.get_default().explosion(place.origin + Vector3.UP, 2.0)
	BFAudio.get_default().play_at(&"explosion", place.origin)
	BF.api.events.emit(&"vehicle_destroyed", {&"vehicle": self})
	send(&"destroyed")
	visual.visible = false
	body.collision_layer = 0
	hurtbox.is_active = false
	speed = 0.0
	body.velocity = Vector3.ZERO
	var leader: BFCharacter = driver
	if leader != null and leader.team == &"hero" and leader.get_player() != null:
		(BF.service(&"death_policy") as BFDeathPolicy).charge_penalty(leader)
	if can_leave:
		for rider: BFCharacter in riders.duplicate():
			leave(rider, true)
		if respawn_seconds <= 0.0:
			queue_free()
			return
	else:
		for rider: BFCharacter in riders:
			rider.visual.visible = false
	get_tree().create_timer(respawn_seconds if can_leave else 1.5, false, true).timeout.connect(_return)


func _return() -> void:
	if not is_inside_tree():
		return
	var place: Transform3D = home if can_leave else (rail.get_return_place(self) if is_instance_valid(rail) else _safe_place)
	body.global_transform = place.orthonormalized()
	heading = body.global_basis.z
	global_transform = body.global_transform
	is_wrecked = false
	health = get_max_health()
	_no_harm = 2.0
	visual.visible = true
	body.collision_layer = BF.LAYER_VEHICLES
	hurtbox.is_active = true
	for index: int in riders.size():
		_seat(riders[index], index)
	BFVfx.get_default().sparkle(body.global_position + Vector3.UP, Color.WHITE, 24)


func get_max_health() -> int:
	return BFHealthModel.get_default().get_vehicle_health(def)


func repair() -> void:
	if def != null:
		health = get_max_health()


func get_height_above_ground(limit: float) -> float:
	var from: Vector3 = body.global_position + Vector3.UP * 0.5
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * (limit + 0.5), BF.LAYER_WORLD | BF.LAYER_OBJECTS)
	var found: Dictionary = body.get_world_3d().direct_space_state.intersect_ray(ray)
	return maxf(from.distance_to(found["position"] as Vector3) - 0.5, 0.0) if not found.is_empty() else INF


## How far the origin is below the water surface. Negative above it, -INF without water.
func get_water_depth() -> float:
	var water: BFWater = BFWater.find_at(self, body.global_position)
	return water.global_position.y - body.global_position.y if water != null else -INF


## Abilities the riders have while they are inside.
func get_rider_tags() -> Array[StringName]:
	var none: Array[StringName] = []
	return def.get_all_tags() if def != null else none


# --- Camera ------------------------------------------------------------------------------------

var _had_others: bool = false


## Players outside of this vehicle.
func _has_others() -> bool:
	return BF.api.players.get_players().any(func(player: BFPlayer) -> bool:
		return is_instance_valid(player.active_character) and (player.active_character as BFCharacter) not in riders)


## The camera stays behind the vehicle. When other players are elsewhere, the riders get their own picture.
func _update_camera() -> void:
	BF.api.camera.pop_mode(self)
	_had_others = _has_others()
	if driver == null or driver.get_player() == null or not def.chase_camera or rail != null:
		return
	var chase: BFCameraChase = BFCameraChase.new()
	chase.vehicle = self
	if not _had_others:
		BF.api.camera.push_mode(self, chase)
		return
	for rider: BFCharacter in riders:
		if rider.get_player() != null:
			BF.api.camera.push_mode(self, chase, rider.get_player().index)


func _exit_tree() -> void:
	if not Engine.is_editor_hint() and BF.api != null:
		BF.api.camera.pop_mode(self)
		for rider: BFCharacter in riders:
			if is_instance_valid(rider):
				rider.riding = null
				rider.mode = BFCharacter.Mode.NORMAL


# --- Logic and checker -------------------------------------------------------------------------

func get_logic_events() -> Array[StringName]:
	return [&"entered", &"left", &"destroyed"]


func get_logic_actions() -> Array[StringName]:
	var actions: Array[StringName] = super()
	actions.append_array([&"eject", &"repair", &"destroy"])
	return actions


func run_action(action: StringName, argument: Variant = null) -> void:
	match action:
		&"eject":
			for rider: BFCharacter in riders.duplicate():
				leave(rider, true)
		&"repair":
			repair()
		&"destroy":
			wreck()
		_:
			super(action, argument)


func describe_for_solver(info: BFSolveInfo) -> void:
	var definition: BFVehicleDef = BF.api.content.get_item(&"vehicles", vehicle) as BFVehicleDef
	if definition == null:
		return
	info.events = [&"entered"]
	info.disappears = true
	info.set_meta(&"gives_tags", get_solver_tags(definition))


## Abilities the Solvability Checker gives to a party with this vehicle.
static func get_solver_tags(definition: BFVehicleDef) -> Array[StringName]:
	var tags: Array[StringName] = definition.get_all_tags()
	if definition.can_fly():
		tags.append(&"fly")
	return tags
