@tool
class_name BFPartnerBrain
extends Node
## Takes care of party characters that no player controls. Helps friends up, helps with heavy objects and follows orders.
## Everything else is up to the [BFPartnerBehavior] of the character.

## Character -> object to stand on or wait at.
var orders: Dictionary[BFCharacter, Node3D] = {}

## Character -> interactable it helps with.
var _helping: Dictionary[BFCharacter, BFInteractable] = {}
var _behaviors: Dictionary[BFCharacter, BFPartnerBehavior] = {}
var _level: BFLevelBase


func _init(level: BFLevelBase) -> void:
	_level = level
	process_physics_priority = -90


## Sends a partner somewhere. Null calls it back.
func order(character: BFCharacter, target: Node3D) -> void:
	if target == null:
		orders.erase(character)
	else:
		orders[character] = target


## The partner walks to an object and holds the special button while somebody else uses it.
func help(character: BFCharacter, item: BFInteractable) -> void:
	_helping[character] = item


## The behavior of the character, or the one of the game settings when it has none.
func get_behavior(character: BFCharacter) -> BFPartnerBehavior:
	var script: GDScript = _find_script(character.def.partner_behavior)
	if script == null:
		script = _find_script(BF.api.config.partner_behavior)
	if script == null:
		script = BFPartnerBehavior
	var current: BFPartnerBehavior = _behaviors.get(character)
	if current == null or current.get_script() != script:
		current = script.new()
		current.character = character
		_behaviors[character] = current
	return current


func _find_script(id: StringName) -> GDScript:
	return BF.api.registry.get_entry(&"partner_behaviors", id) as GDScript if BF.api.registry.has_entry(&"partner_behaviors", id) else null


func _physics_process(delta: float) -> void:
	for character: BFCharacter in _level.get_party():
		if not character.is_alive() or character.mode == BFCharacter.Mode.SEATED:
			continue
		var behavior: BFPartnerBehavior = get_behavior(character)
		if character.get_player() != null:
			orders.erase(character)
			behavior.stuck_time = 0.0
			continue
		_think(character, behavior, delta)


func _think(character: BFCharacter, behavior: BFPartnerBehavior, delta: float) -> void:
	character.intent.clear()
	if _revive(character, behavior, delta):
		return
	var leader: BFCharacter = _find_leader(character)
	if leader == null or _help(character, behavior, delta):
		return
	var post: Node3D = orders.get(character)
	if post != null and not is_instance_valid(post):
		orders.erase(character)
		post = null
	if post != null:
		behavior.walk_to(post.global_position, 0.15, delta)
		return
	behavior.think(leader, delta)


## Goes to a friend who is down. Only the closest free partner does it.
func _revive(character: BFCharacter, behavior: BFPartnerBehavior, delta: float) -> bool:
	for friend: BFCharacter in _level.get_party():
		if not friend.is_down() or friend.team != character.team or _find_rescuer(friend) != character:
			continue
		var point: BFRevivePoint = friend.revive_point
		if point.is_in_range(character):
			behavior.stuck_time = 0.0
			character.intent.set_held(&"special", true)
		elif behavior.stuck_time > 3.0 or character.global_position.distance_to(friend.global_position) > BFPartnerBehavior.TELEPORT_DISTANCE:
			behavior.join(friend)
		else:
			behavior.walk_to(friend.global_position, 0.8, delta)
		return true
	return false


func _find_rescuer(friend: BFCharacter) -> BFCharacter:
	var best: BFCharacter = null
	var best_distance: float = INF
	for member: BFCharacter in _level.get_party():
		if member == friend or member.team != friend.team or member.get_player() != null or not member.is_alive() or member.mode == BFCharacter.Mode.SEATED:
			continue
		var distance: float = member.global_position.distance_to(friend.global_position)
		if distance < best_distance and get_behavior(member).will_revive(friend):
			best = member
			best_distance = distance
	return best


func _help(character: BFCharacter, behavior: BFPartnerBehavior, delta: float) -> bool:
	if not _helping.has(character):
		return false
	var item: Variant = _helping[character]
	if not is_instance_valid(item) or not (item as BFInteractable).is_enabled or (item as BFInteractable).users.all(func(user: BFCharacter) -> bool: return user == character):
		_helping.erase(character)
		return false
	var target: BFInteractable = item
	if target.is_in_range(character):
		character.intent.set_held(&"special", true)
	else:
		behavior.walk_to(target.global_position, 0.3, delta)
	return true


## Prefers players who stand. While all of them are down, the partners stay around and keep fighting.
func _find_leader(character: BFCharacter) -> BFCharacter:
	var standing: BFCharacter = _find_player(character, false)
	return standing if standing != null else _find_player(character, true)


func _find_player(character: BFCharacter, is_down: bool) -> BFCharacter:
	var best: BFCharacter = null
	var best_distance: float = INF
	for player: BFPlayer in BF.api.players.get_players():
		var other: BFCharacter = player.active_character as BFCharacter
		if other != null and (other.is_down() if is_down else other.is_alive()):
			var distance: float = other.global_position.distance_to(character.global_position)
			if distance < best_distance:
				best = other
				best_distance = distance
	return best
