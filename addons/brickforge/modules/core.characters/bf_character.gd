@tool
class_name BFCharacter
extends CharacterBody3D
## A living character: player figure, partner, enemy or boss.

signal hearts_changed
signal died

enum Mode { NORMAL, FLY, SWIM, CLIMB, HANG, SWING, TRAVEL, SEATED, LOCKED, DEAD, CARRIED, CUSTOM, DOWNED }

const GROUP: StringName = &"bf_character"
## Holding special this long while down accepts the defeat. Only without a time limit.
const GIVE_UP_SECONDS: float = 3.0

var def: BFCharacterDef
var variant: BFCharacterVariant
var team: StringName = &"hero"
## Time group in BFTime. Enemies use "enemies", so powers can freeze them.
var time_group: StringName = &"characters"
var intent: BFIntent = BFIntent.new()
var stats: Dictionary[StringName, Variant] = {}
## What the character is doing. CUSTOM means that [member move_mode] is in charge; use [method start_move_mode] for it.
var mode: Mode = Mode.NORMAL:
	set = _set_mode
var facing: Vector3 = Vector3.FORWARD
var visual: BFCharacterVisual
var hurtbox: BFHurtbox
var abilities: Array[BFAbility] = []
## Private copies of the ways of moving from the definition.
var move_modes: Array[BFMoveMode] = []
## The one that is running, or null.
var move_mode: BFMoveMode
## Tags from suits, tools and temporary effects.
var extra_tags: Array[StringName] = []
var move_state: BFMoveState = BFMoveState.new()

## Health in half hearts, or in points when the game counts health in numbers. See [BFHealthModel].
var health: int = 8
## Hits cannot take more than this. Used by boss phases.
var min_health: int = 0
var invulnerable_time: float = 0.0
var stun_time: float = 0.0
var is_blocking: bool = false
## Helpless after a strong hit. Dazed enemies can be lifted or finished with one blow.
var dazed_time: float = 0.0
## Seconds the attack button has been held.
var charge_time: float = 0.0
var dodge_wait: float = 0.0
var is_plunging: bool = false
## Slowed or hurried by effects.
var speed_factor: float = 1.0
var can_be_carried: bool = true
## 0 cannot be pushed.
var knockback_factor: float = 1.0
## Optional rule that decides whether a hit counts: func(hit: BFHit) -> bool. Used by bosses.
var hit_gate: Callable
var effects: Array[BFStatusEffect] = []
var is_invincible: bool = false
## Seconds left for a friend to help. Only counts in the mode DOWNED. INF is without a limit.
var downed_time: float = 0.0
## 0 to 1 while the player holds special to give up.
var give_up_share: float = 0.0
var revive_point: BFRevivePoint
## Who controlled the character when it went down, so changing to a friend does not avoid the penalty.
var downed_player: BFPlayer
var combo: int = 0
var combo_time: float = 0.0
var attack_cooldown: float = 0.0
## Where the character returns after a fall.
var safe_position: Vector3
var busy_with: BFInteractable
## Selected entry of the tool or spell wheel.
var wheel_index: int = 0
var carried: Node3D

## Vehicle the character sits in.
var riding: Node3D
## Picks up things from further away, for example inside a large vehicle.
var reach_bonus: float = 0.0
## Counts as standing even without a floor. Used for previews.
var is_posing: bool = false

var _context: BFAbilityContext
var _last_hit: BFHit
var _may_give_up: bool = false
var _strike_time: float = -1.0
var _strike_amount: int = 0
var _strike_heavy: bool = false
var _respawn_time: float = -1.0
var _safe_timer: float = 0.0
var _step_distance: float = 0.0
var _collision: CollisionShape3D = CollisionShape3D.new()


static func create(definition: BFCharacterDef, outfit: BFCharacterVariant = null) -> BFCharacter:
	var character: BFCharacter = BFCharacter.new()
	character.def = definition
	character.variant = outfit
	character.name = String(definition.id).validate_node_name() if not definition.id.is_empty() else "Character"
	return character


func _init() -> void:
	collision_layer = BF.LAYER_CHARACTERS
	collision_mask = BF.LAYER_WORLD | BF.LAYER_OBJECTS | BF.LAYER_VEHICLES
	floor_snap_length = 0.25
	floor_max_angle = deg_to_rad(50.0)
	add_to_group(GROUP)


func _ready() -> void:
	_context = BFAbilityContext.new(self)
	stats.merge(BF.api.characters.default_stats)
	health = get_max_health()
	_collision.shape = CapsuleShape3D.new()
	add_child(_collision)
	hurtbox = BFHurtbox.attach(self, Vector3(def.radius * 2.2, def.height, def.radius * 2.2), take_hit)
	hurtbox.team = team
	hurtbox.is_priority_target = team == &"enemy"
	_apply_size()
	rebuild()
	safe_position = global_position


func _apply_size() -> void:
	var capsule: CapsuleShape3D = _collision.shape as CapsuleShape3D
	capsule.radius = def.radius
	capsule.height = maxf(def.height, def.radius * 2.0)
	_collision.position.y = capsule.height * 0.5
	hurtbox.size = Vector3(def.radius * 2.2, def.height, def.radius * 2.2)


## Applies the definition and outfit again, for example after a change of suit.
func rebuild() -> void:
	stop_move_mode()
	move_modes.clear()
	for item: BFMoveMode in def.move_modes:
		if item != null:
			move_modes.append(item.duplicate(true) as BFMoveMode)
	abilities.clear()
	var source: Array[BFAbility] = def.abilities
	if variant != null and not variant.abilities.is_empty():
		source = variant.abilities
	for ability: BFAbility in source:
		if ability != null:
			abilities.append(ability.duplicate(true) as BFAbility)
	if wheel_index < def.wheel.size() and def.wheel[wheel_index] != null:
		abilities.append(def.wheel[wheel_index].duplicate(true) as BFAbility)
	if visual != null:
		visual.queue_free()
	visual = BFCharacterVisual.create_for(self)
	add_child(visual)
	visual.set_facing(facing, true)


func set_variant(outfit: BFCharacterVariant) -> void:
	variant = outfit
	rebuild()


## Chooses a tool or spell.
func select_wheel(index: int) -> void:
	if index == wheel_index or index < 0 or index >= def.wheel.size():
		return
	wheel_index = index
	var kept: BFCharacterVisual = visual
	visual = null
	rebuild()
	visual.queue_free()
	visual = kept


## Becomes another character and keeps position and health. Used by shapeshifting.
func set_definition(definition: BFCharacterDef) -> void:
	def = definition
	variant = null
	wheel_index = 0
	rebuild()
	_apply_size()
	health = mini(health, get_max_health())
	hearts_changed.emit()


func get_max_health() -> int:
	return BFHealthModel.get_default().get_max_health(self)


func get_appearance() -> BFFigureAppearance:
	if variant != null and variant.appearance != null:
		return variant.appearance
	return def.appearance


func get_tags() -> Array[StringName]:
	var result: Array[StringName] = def.tags.duplicate()
	if variant != null:
		for tag: StringName in variant.tags:
			if tag not in result:
				result.append(tag)
	for ability: BFAbility in abilities:
		for tag: StringName in ability.grants_tags:
			if tag not in result:
				result.append(tag)
	for ability: BFAbility in def.wheel:
		for tag: StringName in ability.grants_tags:
			if tag not in result:
				result.append(tag)
	var borrowed: Array[StringName] = extra_tags.duplicate()
	for item: BFMoveMode in move_modes:
		borrowed.append_array(item.grants_tags)
	if riding != null:
		borrowed.append_array(riding.call(&"get_rider_tags") as Array[StringName])
	for tag: StringName in borrowed:
		if tag not in result:
			result.append(tag)
	return result


func has_tag(tag: StringName) -> bool:
	return tag in get_tags()


func get_player() -> BFPlayer:
	return BF.api.players.get_controller_of(self)


func get_stat(id: StringName) -> Variant:
	return stats.get(id)


func set_stat(id: StringName, value: Variant) -> void:
	stats[id] = value


func get_context() -> BFAbilityContext:
	return _context


func is_grounded() -> bool:
	return is_posing or is_on_floor()


## False while the character is defeated, and also while it is down.
func is_alive() -> bool:
	return mode not in [Mode.DEAD, Mode.DOWNED]


## Lies on the ground and waits for a friend.
func is_down() -> bool:
	return mode == Mode.DOWNED


func has_downed_limit() -> bool:
	return is_finite(downed_time)


func can_act() -> bool:
	return stun_time <= 0.0 and mode not in [Mode.DEAD, Mode.DOWNED, Mode.LOCKED, Mode.TRAVEL, Mode.CARRIED]


func _physics_process(unscaled_delta: float) -> void:
	var delta: float = BF.api.time.scaled_delta(time_group, unscaled_delta)
	if delta <= 0.0:
		return
	if mode == Mode.DEAD:
		_wait_for_respawn(delta)
		return
	if mode == Mode.DOWNED:
		_wait_for_help(delta)
		return
	_count_down(delta)
	if can_act():
		_use_actions(delta)
	if not _run_move_modes(delta):
		(BF.service(&"movement") as BFMovementController).move(self, delta)
	if is_plunging and (is_on_floor() or mode != Mode.NORMAL):
		(BF.service(&"combat") as BFCombatSystem).land_plunge(self)
	_after_move(delta)
	visual.update_pose(self, delta)
	intent.finish_frame()


func _set_mode(value: Mode) -> void:
	var ended: BFMoveMode = move_mode if mode == Mode.CUSTOM and value != Mode.CUSTOM else null
	# Nobody can return to a mode that has ended.
	mode = value if value != Mode.CUSTOM or move_mode != null else Mode.NORMAL
	if ended != null:
		move_mode = null
		ended.on_exit(_context)


## Lets a way of moving take over. Abilities can start modes that are not in the definition.
func start_move_mode(new_mode: BFMoveMode) -> void:
	stop_move_mode()
	stop_using()
	move_mode = new_mode
	mode = Mode.CUSTOM
	new_mode.on_enter(_context)


func stop_move_mode() -> void:
	if mode == Mode.CUSTOM:
		mode = Mode.NORMAL


## True when the character may attack, block and grab: it walks, or its way of moving allows it.
func can_fight() -> bool:
	return mode == Mode.NORMAL or (mode == Mode.CUSTOM and move_mode.can_fight)


## Returns true when a mode moved the character in this frame.
func _run_move_modes(delta: float) -> bool:
	if mode == Mode.CUSTOM and not can_act():
		stop_move_mode()
	if mode == Mode.NORMAL and can_act() and busy_with == null and carried == null and not is_plunging and move_state.dodge_time <= 0.0:
		for item: BFMoveMode in move_modes:
			if item.can_start(_context):
				start_move_mode(item)
				break
	if mode != Mode.CUSTOM:
		return false
	var running: BFMoveMode = move_mode
	if not running.on_move(_context, delta) and move_mode == running:
		stop_move_mode()
	visual.set_facing(facing)
	return true


func _count_down(delta: float) -> void:
	invulnerable_time = maxf(invulnerable_time - delta, 0.0)
	stun_time = maxf(stun_time - delta, 0.0)
	attack_cooldown = maxf(attack_cooldown - delta, 0.0)
	combo_time = maxf(combo_time - delta, 0.0)
	dazed_time = maxf(dazed_time - delta, 0.0)
	if not effects.is_empty():
		_update_effects(delta)
	if stun_time > 0.0:
		is_blocking = false
	for ability: BFAbility in abilities:
		ability.cooldown_left = maxf(ability.cooldown_left - delta, 0.0)
	if _strike_time >= 0.0:
		_strike_time -= delta
		if _strike_time < 0.0:
			(BF.service(&"combat") as BFCombatSystem).strike(self, _strike_amount, _strike_heavy)


func _use_actions(delta: float) -> void:
	for ability: BFAbility in abilities:
		if ability.activation == BFAbility.Activation.PASSIVE:
			ability.on_passive_tick(_context, delta)
	if mode == Mode.SEATED:
		return
	(BF.service(&"combat") as BFCombatSystem).update(self, delta)
	if is_blocking or move_state.dodge_time > 0.0:
		return
	_use_special(delta)
	if intent.is_pressed(&"special_alt"):
		_try_abilities(&"special_alt")
	for action: StringName in BF.api.input.get_actions():
		if intent.is_pressed(action):
			_try_abilities(action)
	if busy_with == null and carried == null and attack_cooldown <= 0.0 and intent.is_pressed(&"attack") and mode not in [Mode.CLIMB, Mode.HANG, Mode.SWING] and (mode != Mode.CUSTOM or can_fight()):
		if not _try_abilities(&"attack"):
			(BF.service(&"combat") as BFCombatSystem).start_attack(self)
	_run_held_abilities(delta)


## Special first looks for something to use, then for an ability.
func _use_special(delta: float) -> void:
	if busy_with != null:
		if not is_instance_valid(busy_with) or not intent.is_held(&"special") or not busy_with.can_use(self):
			stop_using()
		else:
			busy_with.use_hold(self, delta)
		return
	if not intent.is_pressed(&"special"):
		return
	var item: BFInteractable = BFInteractable.find_best(self)
	if item != null:
		busy_with = item
		item.use_begin(self)
	elif not (carried is BFCharacter) and not (BF.service(&"combat") as BFCombatSystem).try_grab(self) and not _try_abilities(&"special"):
		BFInteractable.explain_refusal(self)


func stop_using() -> void:
	var item: BFInteractable = busy_with
	busy_with = null
	if is_instance_valid(item):
		item.use_end(self)


func _try_abilities(action: StringName) -> bool:
	for ability: BFAbility in abilities:
		if ability.input_action == action and ability.activation != BFAbility.Activation.PASSIVE and use_ability(ability):
			return true
	return false


## Starts an ability if it is ready.
func use_ability(ability: BFAbility) -> bool:
	if ability.activation == BFAbility.Activation.TOGGLE and ability.is_active:
		ability.is_active = false
		ability.on_release(_context)
		return true
	if ability.cooldown_left > 0.0 or not ability.can_activate(_context):
		return false
	var event: BFEvent = BF.api.events.emit(&"ability_requested", {&"character": self, &"ability": ability})
	if event.is_cancelled():
		return false
	ability.cooldown_left = ability.cooldown
	ability.is_active = ability.activation != BFAbility.Activation.PRESS
	ability.on_activate(_context)
	BF.api.events.emit(&"ability_used", {&"character": self, &"ability": ability})
	return true


func _run_held_abilities(delta: float) -> void:
	for ability: BFAbility in abilities:
		if not ability.is_active or ability.activation == BFAbility.Activation.PASSIVE:
			continue
		if ability.activation == BFAbility.Activation.TOGGLE or intent.is_held(ability.input_action):
			ability.on_hold(_context, delta)
		else:
			ability.is_active = false
			ability.on_release(_context)


func schedule_strike(seconds: float, amount: int, heavy: bool) -> void:
	_strike_time = seconds
	_strike_amount = amount
	_strike_heavy = heavy


## Plays a one-time animation on top of the movement.
func play_action(animation: StringName, seconds: float) -> void:
	visual.play_action(animation, seconds)


func face_towards(point: Vector3) -> void:
	var direction: Vector3 = point - global_position
	direction.y = 0.0
	if direction.length_squared() > 0.001:
		facing = direction.normalized()


func _after_move(delta: float) -> void:
	if is_on_floor():
		_step_distance += Vector2(velocity.x, velocity.z).length() * delta
		if _step_distance > 1.5:
			_step_distance = 0.0
			BFAudio.get_default().play_at(def.footstep_sound, global_position)
		_safe_timer += delta
		if _safe_timer > 0.4 and mode in [Mode.NORMAL, Mode.CUSTOM]:
			_safe_timer = 0.0
			safe_position = global_position
	else:
		_safe_timer = 0.0


## Turns a direction on the ground a bit towards another one. Works for opposite directions too, unlike slerp.
static func turn(from: Vector3, to: Vector3, weight: float) -> Vector3:
	var angle: float = lerp_angle(atan2(from.x, from.z), atan2(to.x, to.z), clampf(weight, 0.0, 1.0))
	return Vector3(sin(angle), 0.0, cos(angle))


func take_hit(hit: BFHit) -> void:
	if not is_alive() or invulnerable_time > 0.0 or is_invincible:
		return
	for tag: StringName in hit.tags:
		if tag in def.immunities:
			BFVfx.get_default().sparkle(global_position + Vector3.UP, Color.WHITE, 4)
			return
	if is_blocking and hit.source != null and facing.dot(hit.source.global_position - global_position) > 0.0:
		_bounce_off()
		if not hit.is_heavy:
			return
		# Strong blows break the guard.
		daze(1.2)
		return
	if hit_gate.is_valid() and not bool(hit_gate.call(hit)):
		_bounce_off()
		return
	if BF.api.events.emit(&"character_damaged", {&"character": self, &"hit": hit}).is_cancelled():
		return
	var combat: BFCombatSystem = BF.service(&"combat")
	health = maxi(health - BFHealthModel.get_default().get_damage(self, hit), mini(min_health, health))
	velocity += hit.knockback * knockback_factor
	hearts_changed.emit()
	if health == 0:
		_lose(hit)
		return
	invulnerable_time = 1.0 if team == &"hero" else 0.15
	if knockback_factor > 0.0:
		stun_time = maxf(stun_time, 0.3 if hit.is_heavy else 0.12)
	combat.apply_effects(self, hit)
	play_action(&"hurt", 0.25)
	BFAudio.get_default().play_at(&"hurt", global_position, def.voice_pitch)


func _bounce_off() -> void:
	BFAudio.get_default().play_at(&"hit", global_position, 1.6)
	BFVfx.get_default().sparkle(global_position + Vector3.UP + facing * 0.5, Color.WHITE, 5)


## Damage without a blow, for example from burning.
func lose_health(half_hearts: int, source: BFCharacter = null) -> void:
	lose_units(BFHealthModel.get_default().from_half_hearts(half_hearts), source)


## The same in units of [member health]: points when the game counts health in numbers.
func lose_units(units: int, source: BFCharacter = null) -> void:
	if not is_alive() or is_invincible or units <= 0:
		return
	health = maxi(health - units, mini(min_health, health))
	hearts_changed.emit()
	if health == 0:
		_lose(BFHit.make(source if is_instance_valid(source) else null, 1))


## Stuns and leaves the character open for grabs and finishing blows.
func daze(seconds: float) -> void:
	stun(seconds)
	if can_be_carried:
		dazed_time = maxf(dazed_time, seconds)


func add_effect(effect: BFStatusEffect) -> void:
	for old: BFStatusEffect in effects.duplicate():
		if old.tag == effect.tag:
			old.stop()
			effects.erase(old)
	effects.append(effect)
	_update_effects(0.0)


func clear_effects() -> void:
	for effect: BFStatusEffect in effects:
		effect.stop()
	effects.clear()
	speed_factor = 1.0


func _update_effects(delta: float) -> void:
	speed_factor = 1.0
	for effect: BFStatusEffect in effects.duplicate():
		if effect.update(self, delta):
			if effect.type.slow_seconds > 0.0:
				speed_factor = minf(speed_factor, effect.type.slow_factor)
		else:
			effect.stop()
			effects.erase(effect)


func get_height_above_ground() -> float:
	var from: Vector3 = global_position + Vector3.UP * 0.1
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 20.0, BF.LAYER_WORLD | BF.LAYER_OBJECTS)
	var found: Dictionary = get_world_3d().direct_space_state.intersect_ray(ray)
	return from.distance_to(found["position"] as Vector3) if not found.is_empty() else INF


func heal(half_hearts: int) -> void:
	heal_units(BFHealthModel.get_default().from_half_hearts(half_hearts))


## The same in units of [member health].
func heal_units(units: int) -> void:
	if is_alive() and health < get_max_health():
		health = mini(health + units, get_max_health())
		hearts_changed.emit()


func stun(seconds: float) -> void:
	stun_time = maxf(stun_time, seconds)
	stop_using()


## Returns true when the shot was sent back.
func try_deflect(projectile: BFProjectile) -> bool:
	if not (is_blocking and def.can_deflect) or facing.dot(projectile.velocity) > 0.0:
		return false
	projectile.team = team
	projectile.velocity = -projectile.velocity
	if is_instance_valid(projectile.source):
		projectile.velocity = (projectile.source.hurtbox.get_center() - projectile.global_position).normalized() * projectile.speed
	projectile.source = self
	BFAudio.get_default().play_at(&"hit", global_position, 2.0)
	return true


## Defeats the character no matter how many hearts are left. Falls end here too: nobody waits for help at the bottom.
func defeat(hit: BFHit = null) -> void:
	if mode != Mode.DEAD:
		health = 0
		hearts_changed.emit()
		_die(hit if hit != null else BFHit.make(null, 0))


## The last heart is gone.
func _lose(hit: BFHit) -> void:
	if team == &"hero" and riding == null and (BF.service(&"death_policy") as BFDeathPolicy).goes_down(self):
		if not BF.api.events.emit(&"character_downed", {&"character": self, &"hit": hit}).is_cancelled():
			_go_down(hit)
			return
	_die(hit)


func _stop_everything() -> void:
	stop_using()
	clear_effects()
	is_blocking = false
	is_plunging = false
	charge_time = 0.0
	dazed_time = 0.0


func _go_down(hit: BFHit) -> void:
	_stop_everything()
	_strike_time = -1.0
	for ability: BFAbility in abilities:
		if ability.is_active and ability.activation != BFAbility.Activation.PASSIVE:
			ability.is_active = false
			ability.on_release(_context)
	_last_hit = hit
	downed_player = get_player()
	mode = Mode.DOWNED
	downed_time = (BF.service(&"death_policy") as BFDeathPolicy).get_downed_seconds(self)
	give_up_share = 0.0
	_may_give_up = false
	stun_time = 0.0
	hurtbox.is_active = false
	revive_point = BFRevivePoint.create(self)
	var level: BFLevel = BFLevel.current
	revive_point.level = level
	if level != null:
		level.add_effect(revive_point)
	else:
		get_parent().add_child(revive_point)
	revive_point.global_position = global_position
	BFAudio.get_default().play_at(&"death", global_position, def.voice_pitch)
	var message: String = tr("%s is down! Hold special next to them to help.") % def.display_name
	if downed_player != null and not has_downed_limit():
		message += "\n" + tr("While you are down: hold special to give up.")
	BFHud.show_message(message, 4.0)


## Lies there and falls to the ground if needed. The time stands still while somebody helps.
func _wait_for_help(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
	velocity.y -= BFMoveMode.get_gravity() * delta
	move_and_slide()
	visual.update_pose(self, delta)
	var is_helped: bool = is_instance_valid(revive_point) and revive_point.is_being_helped()
	_count_giving_up(0.0 if is_helped else delta)
	intent.finish_frame()
	if is_helped:
		return
	downed_time -= delta
	if downed_time <= 0.0 or give_up_share >= 1.0 or not (BF.service(&"death_policy") as BFDeathPolicy).can_be_rescued(self):
		_die(_last_hit)


## The button must be pressed again after going down, because the player may still hold it from before.
func _count_giving_up(delta: float) -> void:
	if has_downed_limit() or get_player() == null or not intent.is_held(&"special"):
		_may_give_up = false
	elif intent.is_pressed(&"special"):
		_may_give_up = true
	give_up_share = give_up_share + delta / GIVE_UP_SECONDS if _may_give_up and delta > 0.0 else 0.0


## Gets up again. [param helper] may be null.
func revive(helper: BFCharacter = null) -> void:
	if mode != Mode.DOWNED:
		return
	mode = Mode.NORMAL
	downed_player = null
	health = clampi(roundi(get_max_health() * BF.api.config.revive_health), 1, get_max_health())
	invulnerable_time = 2.0
	hurtbox.is_active = true
	hearts_changed.emit()
	BFVfx.get_default().sparkle(global_position + Vector3.UP, Color("7dff8a"), 20)
	BFAudio.get_default().play_at(&"build", global_position)
	BF.api.events.emit(&"character_revived", {&"character": self, &"helper": helper})


func _die(hit: BFHit) -> void:
	_stop_everything()
	mode = Mode.DEAD
	velocity = Vector3.ZERO
	visual.visible = false
	hurtbox.is_active = false
	collision_layer = 0
	var look: BFFigureAppearance = get_appearance()
	BFVfx.get_default().brick_burst(global_position + Vector3.UP * 0.8, [look.skin, look.torso, look.legs, look.arms], 7)
	BFAudio.get_default().play_at(&"death", global_position, def.voice_pitch)
	died.emit()
	BF.api.events.emit(&"character_defeated", {&"character": self, &"hit": hit})
	if team == &"hero":
		(BF.service(&"death_policy") as BFDeathPolicy).handle_death(self)
	downed_player = null


func respawn_after(seconds: float) -> void:
	_respawn_time = seconds


func _wait_for_respawn(delta: float) -> void:
	if _respawn_time < 0.0:
		return
	_respawn_time -= delta
	if _respawn_time < 0.0:
		respawn_at(safe_position)


func respawn_at(point: Vector3) -> void:
	global_position = point + Vector3.UP * 0.1
	velocity = Vector3.ZERO
	mode = Mode.NORMAL
	health = get_max_health()
	invulnerable_time = 2.0
	stun_time = 0.0
	visual.visible = true
	hurtbox.is_active = true
	collision_layer = BF.LAYER_CHARACTERS
	hearts_changed.emit()
	BFVfx.get_default().sparkle(global_position + Vector3.UP, Color.WHITE, 16)
	BF.api.events.emit(&"character_respawned", {&"character": self})
