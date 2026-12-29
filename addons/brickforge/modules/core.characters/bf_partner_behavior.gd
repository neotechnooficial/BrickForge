@tool
class_name BFPartnerBehavior
extends RefCounted
## How a character moves while no player controls it. This class is the classic helper: it follows and fights enemies nearby.
## Extend it and register the script in "partner_behaviors". Every character gets its own copy.
## [BFPartnerBrain] takes care of orders, helping hands and friends who are down, so think() only runs when nothing of that is to do.

const FOLLOW_DISTANCE: float = 2.6
const TELEPORT_DISTANCE: float = 16.0

var character: BFCharacter
## Enemies closer than this are attacked. 0 never fights.
var fight_distance: float = 6.0
## Seconds without getting ahead.
var stuck_time: float = 0.0

var _attack_wait: float = 0.0


## Runs every physics frame. [param leader] is the closest character of a player.
## It is down when no player is standing.
## Set [code]character.intent[/code], or use the functions below. The intent is empty at the beginning.
func think(leader: BFCharacter, delta: float) -> void:
	if catch_up(leader):
		return
	var enemy: BFCharacter = find_enemy(fight_distance)
	if enemy != null:
		fight(enemy, delta)
	else:
		follow(leader, delta)


## Return false when this character does not help the friend up.
func will_revive(_friend: BFCharacter) -> bool:
	return true


## Jumps to the leader when it is too far away. Returns true when that happened.
func catch_up(leader: BFCharacter) -> bool:
	var gap: float = character.global_position.distance_to(leader.global_position)
	if gap <= TELEPORT_DISTANCE and (stuck_time <= 3.0 or gap <= 4.0):
		return false
	join(leader)
	return true


func follow(leader: BFCharacter, delta: float) -> void:
	if character.global_position.distance_to(leader.global_position) > FOLLOW_DISTANCE:
		walk_to(leader.global_position, FOLLOW_DISTANCE, delta)
		return
	stuck_time = 0.0
	# Step out of the way of the leader.
	var side: Vector3 = character.global_position - leader.global_position
	side.y = 0.0
	if side.length() < 0.8 and leader.intent.move.length() > 0.2:
		character.intent.move = side.normalized() if side.length() > 0.05 else Vector3.RIGHT


func walk_to(point: Vector3, near: float, delta: float) -> void:
	var offset: Vector3 = point - character.global_position
	var flat: Vector3 = Vector3(offset.x, 0.0, offset.z)
	if flat.length() <= near:
		stuck_time = 0.0
		return
	character.intent.move = flat.normalized() * clampf(flat.length(), 0.35, 1.0)
	var speed: float = Vector2(character.get_real_velocity().x, character.get_real_velocity().z).length()
	stuck_time = stuck_time + delta if speed < 0.8 else 0.0
	# Jump over things, and tap again for a double jump.
	if character.is_on_wall() or (offset.y > 0.8 and flat.length() < 3.0):
		character.intent.set_held(&"jump", fmod(stuck_time, 0.6) < 0.35)


func fight(enemy: BFCharacter, delta: float) -> void:
	if character.global_position.distance_to(enemy.global_position) > character.def.melee_reach + 0.4:
		walk_to(enemy.global_position, character.def.melee_reach, delta)
		return
	character.face_towards(enemy.global_position)
	_attack_wait -= delta
	if _attack_wait <= 0.0:
		character.intent.set_held(&"attack", true)
		_attack_wait = randf_range(0.7, 1.3)


## Appears behind a friend who stands on the ground.
func join(friend: BFCharacter) -> void:
	if not friend.is_on_floor():
		return
	character.global_position = friend.global_position - friend.facing * 0.9 + Vector3.UP * 0.2
	character.velocity = Vector3.ZERO
	character.mode = BFCharacter.Mode.NORMAL
	stuck_time = 0.0
	BFVfx.get_default().sparkle(character.global_position + Vector3.UP, Color.WHITE, 8)


## The closest living enemy, or null.
func find_enemy(max_distance: float) -> BFCharacter:
	var best: BFCharacter = null
	var best_distance: float = max_distance
	for node: Node in character.get_tree().get_nodes_in_group(BFCharacter.GROUP):
		var other: BFCharacter = node
		if other.team != &"enemy" or not other.is_alive():
			continue
		var distance: float = other.global_position.distance_to(character.global_position)
		if distance < best_distance:
			best = other
			best_distance = distance
	return best
