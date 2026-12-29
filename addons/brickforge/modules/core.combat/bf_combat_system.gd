@tool
class_name BFCombatSystem
extends RefCounted
## Attack rules. This class is the service interface and the classic implementation.

## Hold attack this long for a charged attack.
const CHARGE_SECONDS: float = 0.55
const TEAM_UP_SECONDS: float = 8.0
const TEAM_UP_DISTANCE: float = 2.0

var _team_up_ready_at: int = 0


## Called every frame for characters that can act. Handles guard, dodge and charged attacks.
func update(character: BFCharacter, delta: float) -> void:
	character.dodge_wait = maxf(character.dodge_wait - delta, 0.0)
	var is_free: bool = character.busy_with == null and character.can_fight() and character.carried == null
	if is_free and character.intent.is_pressed(&"guard") and (not character.def.can_block or character.intent.move.length() > 0.3):
		dodge(character)
	character.is_blocking = is_free and character.def.can_block and character.intent.is_held(&"guard") and character.move_state.dodge_time <= 0.0
	if not is_free or character.is_blocking:
		character.charge_time = 0.0
		return
	if character.intent.is_held(&"attack"):
		var before: float = character.charge_time
		character.charge_time += delta
		if character.charge_time >= CHARGE_SECONDS and before < CHARGE_SECONDS:
			BFVfx.get_default().ring(character.global_position, Color(1.0, 0.9, 0.4), 0.9)
			BFAudio.get_default().play_at(&"magic", character.global_position, 1.4)
	else:
		if character.charge_time >= CHARGE_SECONDS and character.attack_cooldown <= 0.0:
			charged_attack(character)
		character.charge_time = 0.0


## Rolls out of the way. Nothing hurts during the roll.
func dodge(character: BFCharacter) -> void:
	if character.dodge_wait > 0.0 or not character.is_on_floor():
		return
	if character.intent.move.length() > 0.3:
		character.facing = character.intent.move.normalized()
	character.dodge_wait = 0.7
	character.move_state.dodge_time = 0.32
	character.invulnerable_time = maxf(character.invulnerable_time, 0.36)
	character.play_action(&"roll", 0.34)
	BFAudio.get_default().play_at(&"swing", character.global_position, 0.8)


## Wide blow all around. Two friends next to each other do a team-up attack.
func charged_attack(character: BFCharacter) -> void:
	var partner: BFCharacter = _find_team_up_partner(character)
	var radius: float = character.def.melee_reach * BFMeleeStyle.of(character).reach * 1.6 + 0.8
	var hit: BFHit = make_melee_hit(character, 3.0)
	if partner != null:
		_team_up_ready_at = Time.get_ticks_msec() + int(TEAM_UP_SECONDS * 1000.0)
		radius = 4.5
		var help: BFHit = make_melee_hit(partner, 3.0)
		var both: int = hit.points + help.points if hit.points > 0 and help.points > 0 else 0
		hit.amount += help.amount
		if both > 0:
			hit.points = both
		for fighter: BFCharacter in [character, partner] as Array[BFCharacter]:
			fighter.play_action(&"spin", 0.6)
			fighter.invulnerable_time = maxf(fighter.invulnerable_time, 0.8)
			fighter.charge_time = 0.0
		BFVfx.get_default().ring(character.global_position, Color(1.0, 0.85, 0.3), radius, 0.5)
		BF.api.camera.shake(0.4)
		BF.api.events.emit(&"team_up_attack", {&"character": character, &"partner": partner})
	else:
		character.play_action(&"slam" if character.has_tag(&"big_fig") else &"spin", 0.45)
	hit.is_heavy = true
	hit.dazes = 1.6
	character.attack_cooldown = 0.6
	_hit_around(character, radius, hit)


func _hit_around(character: BFCharacter, radius: float, hit: BFHit) -> void:
	hit.pushes_away = 4.0
	hit_area(character.global_position + Vector3.UP * 0.6, radius, hit)
	BFVfx.get_default().ring(character.global_position, Color(1.0, 0.95, 0.7), radius)
	BFAudio.get_default().play_at(&"hit", character.global_position, 0.7)


func _find_team_up_partner(character: BFCharacter) -> BFCharacter:
	if character.team != &"hero" or Time.get_ticks_msec() < _team_up_ready_at:
		return null
	for node: Node in character.get_tree().get_nodes_in_group(BFCharacter.GROUP):
		var other: BFCharacter = node
		if other == character or other.team != character.team or not other.can_act() or other.global_position.distance_to(character.global_position) > TEAM_UP_DISTANCE:
			continue
		# A second player always joins in, a partner needs the ability.
		if (other.get_player() != null and character.get_player() != null) or other.has_tag(&"buddy_up") or character.has_tag(&"buddy_up"):
			return other
	return null


## Attack in the air: drops down and hits everything around the landing.
func start_plunge(character: BFCharacter) -> void:
	character.is_plunging = true
	character.velocity = Vector3(character.velocity.x * 0.3, -15.0, character.velocity.z * 0.3)
	character.play_action(&"slam", 0.6)


func land_plunge(character: BFCharacter) -> void:
	character.is_plunging = false
	var is_big: bool = character.has_tag(&"big_fig") or character.has_tag(&"super_strength")
	var hit: BFHit = make_melee_hit(character, 2.0)
	hit.is_heavy = true
	hit.dazes = 1.2 if is_big else 0.0
	character.attack_cooldown = 0.35
	_hit_around(character, 3.2 if is_big else 1.7, hit)
	BF.api.camera.shake(0.35 if is_big else 0.12)


## Lifts a dazed enemy. Strong characters lift anybody of normal size.
func try_grab(character: BFCharacter) -> bool:
	if character.carried != null or not character.can_fight():
		return false
	var is_strong: bool = character.has_tag(&"super_strength") or character.has_tag(&"big_fig")
	for other: BFCharacter in character.get_context().get_characters(character.def.radius + 1.4):
		if other.def.height > 2.2 or other.hit_gate.is_valid() or not other.can_be_carried or not (is_strong or other.dazed_time > 0.0):
			continue
		if other.mode in [BFCharacter.Mode.NORMAL, BFCharacter.Mode.FLY] and character.facing.dot((other.global_position - character.global_position).normalized()) > 0.0:
			BFGrab.start(character, other)
			return true
	return false


## Finishes a dazed enemy with one blow.
func _try_finisher(character: BFCharacter) -> bool:
	if character.team != &"hero":
		return false
	for other: BFCharacter in character.get_context().get_characters(character.def.melee_reach + 1.6):
		if other.dazed_time <= 0.0 or other.hit_gate.is_valid():
			continue
		character.face_towards(other.global_position)
		character.play_action(&"overhead", 0.45)
		character.attack_cooldown = 0.45
		character.invulnerable_time = maxf(character.invulnerable_time, 0.5)
		BF.api.events.emit(&"finisher_performed", {&"character": character, &"target": other})
		var hit: BFHit = BFHit.make(character, maxi(other.health, 1), character.def.melee_tags).with_points(other.health)
		hit.is_heavy = true
		other.defeat(hit)
		BF.api.camera.shake(0.2)
		return true
	return false


## A blow with the weapon of the character, [param factor] times as strong as normal.
func make_melee_hit(character: BFCharacter, factor: float = 1.0) -> BFHit:
	return BFHit.make(character, roundi(character.def.melee_damage * factor), character.def.melee_tags).with_points(roundi(character.def.melee_points * factor))


## Final damage of a hit after weaknesses and difficulty. In half hearts,
## or in points when the game counts health in numbers: then [code]hit.amount[/code] is in points too.
func get_damage(character: BFCharacter, hit: BFHit) -> int:
	var amount: float = hit.amount
	for tag: StringName in hit.tags:
		if tag in character.def.weaknesses:
			amount *= 2.0
			break
	var config: BFGameConfig = BF.api.config
	if character.team == &"hero":
		amount *= config.get_damage_factor()
		if not config.half_hearts and BFHealthModel.get_default().uses_hearts():
			amount = ceilf(amount * 0.5) * 2.0
	return maxi(roundi(amount), 1 if hit.amount > 0 else 0)


## Freezing, burning and so on.
func apply_effects(character: BFCharacter, hit: BFHit) -> void:
	# Bosses are never stunned by blows.
	if character.hit_gate.is_valid():
		return
	if hit.dazes > 0.0:
		character.daze(hit.dazes)
	for tag: StringName in hit.tags:
		var type: BFDamageType = BFDamageType.find(tag)
		if type != null and tag not in character.def.immunities:
			character.add_effect(BFStatusEffect.start(character, tag, type, hit.source))


## Called when a character presses attack.
func start_attack(character: BFCharacter) -> void:
	if not character.is_on_floor() and character.mode == BFCharacter.Mode.NORMAL and not character.is_plunging and character.get_height_above_ground() > 0.9:
		start_plunge(character)
		return
	if _try_finisher(character):
		return
	var style: BFMeleeStyle = BFMeleeStyle.of(character)
	character.combo = (character.combo + 1) % style.animations.size() if character.combo_time > 0.0 else 0
	character.combo_time = style.pause + 0.42
	character.play_action(style.animations[character.combo], style.seconds)
	character.attack_cooldown = style.pause
	BFAudio.get_default().play_at(style.sound, character.global_position)
	var target: BFHurtbox = _nearest_target(character, 2.6 * style.reach)
	if target != null:
		character.face_towards(target.get_center())
		character.velocity += character.facing * style.lunge
	character.schedule_strike(style.strike_after, character.def.melee_damage, character.combo == style.animations.size() - 1)


## The moment the weapon connects.
func strike(character: BFCharacter, amount: int, heavy: bool) -> void:
	var style: BFMeleeStyle = BFMeleeStyle.of(character)
	var factor: float = style.heavy_factor if heavy else 1.0
	var hit: BFHit = BFHit.make(character, roundi(amount * factor), character.def.melee_tags)
	if character.def.melee_points > 0:
		hit.points = roundi(character.def.melee_points * factor * amount / maxf(character.def.melee_damage, 1.0))
	hit.is_heavy = heavy
	hit.knockback = character.facing * (style.heavy_knockback if heavy else style.knockback)
	var reach: float = character.def.melee_reach * style.reach
	var ahead: float = 0.0 if style.hits_around else reach * 0.6
	var center: Vector3 = character.global_position + character.facing * ahead + Vector3.UP * character.def.height * 0.45
	if hit_area(center, reach * (1.25 if style.hits_around else 1.0), hit) > 0:
		BFAudio.get_default().play_at(&"hit", center)


## Hits everything in a sphere. Returns the number of targets.
func hit_area(center: Vector3, radius: float, hit: BFHit) -> int:
	var count: int = 0
	var context: Node = hit.source if hit.source != null and hit.source.is_inside_tree() else BF.api.host
	hit.position = center
	for box: BFHurtbox in BFHurtbox.get_all(context):
		if box.can_be_hurt_by(hit.source) and box.distance_to(center) <= radius:
			if hit.pushes_away > 0.0:
				hit.knockback = ((box.get_center() - center) * Vector3(1.0, 0.0, 1.0)).normalized() * hit.pushes_away
			box.receive(hit)
			count += 1
	return count


func _nearest_target(character: BFCharacter, distance: float) -> BFHurtbox:
	var best: BFHurtbox = null
	for box: BFHurtbox in BFHurtbox.get_all(character):
		var gap: float = box.distance_to(character.global_position + Vector3.UP * 0.5)
		if box.can_be_hurt_by(character) and gap < distance and box.reacts_to(character.def.melee_tags):
			best = box
			distance = gap
	return best
