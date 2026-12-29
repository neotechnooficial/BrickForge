@tool
class_name BFAbilityContext
extends RefCounted
## What an ability can see and do.

var character: BFCharacter


func _init(owner: BFCharacter) -> void:
	character = owner


func get_origin() -> Vector3:
	return character.global_position + Vector3.UP * character.def.height * 0.55


## Direction the character aims at: a target in front, or straight ahead.
func get_aim() -> Vector3:
	var target: BFHurtbox = get_aim_target()
	if target != null:
		return (target.get_center() - get_origin()).normalized()
	return character.facing


## Best thing to shoot at, within [param distance] and roughly in front.
## Objects the tags cannot hurt are ignored.
func get_aim_target(distance: float = 14.0, tags: Array[StringName] = []) -> BFHurtbox:
	var best: BFHurtbox = null
	var best_score: float = INF
	for box: BFHurtbox in BFHurtbox.get_all(character):
		if not box.can_be_hurt_by(character) or (not tags.is_empty() and not box.reacts_to(tags)):
			continue
		var offset: Vector3 = box.get_center() - get_origin()
		var length: float = offset.length()
		var angle: float = character.facing.angle_to(Vector3(offset.x, 0.0, offset.z)) if length > 0.8 else 0.0
		if length > distance or angle > 0.7:
			continue
		var score: float = length * (1.0 + angle * 2.0) * (0.6 if box.is_priority_target else 1.0)
		if score < best_score:
			best_score = score
			best = box
	return best


## Interactables within [param distance] that need [param tag]. Empty tag means all.
func get_interactables(tag: StringName = &"", distance: float = 4.0) -> Array[BFInteractable]:
	var result: Array[BFInteractable] = []
	for item: BFInteractable in BFInteractable.get_all(character):
		var fits: bool = tag.is_empty() or tag in item.required.all_of or tag in item.required.any_of
		if fits and item.is_enabled and item.global_position.distance_to(character.global_position) <= distance:
			result.append(item)
	return result


func spawn_projectile(projectile: BFProjectile, direction: Vector3 = get_aim()) -> void:
	projectile.source = character
	projectile.velocity = direction * projectile.speed
	get_world_root().add_child(projectile)
	projectile.global_position = get_origin() + character.facing * 0.5


## [param amount] is in half hearts. [param points] is the exact damage for games that count health in numbers.
func area_effect(center: Vector3, radius: float, amount: int, tags: Array[StringName], points: int = 0) -> int:
	var hit: BFHit = BFHit.make(character, amount, tags).with_points(points)
	return (BF.service(&"combat") as BFCombatSystem).hit_area(center, radius, hit)


## Living characters of other teams within [param radius].
func get_characters(radius: float, center: Vector3 = character.global_position) -> Array[BFCharacter]:
	var result: Array[BFCharacter] = []
	for node: Node in character.get_tree().get_nodes_in_group(BFCharacter.GROUP):
		var other: BFCharacter = node
		if other.team != character.team and other.is_alive() and other.global_position.distance_to(center) <= radius:
			result.append(other)
	return result


## Shortens a line at the first wall.
func stop_at_wall(from: Vector3, to: Vector3) -> Vector3:
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, to, BF.LAYER_WORLD | BF.LAYER_OBJECTS)
	var found: Dictionary = character.get_world_3d().direct_space_state.intersect_ray(query)
	return found.get("position", to)


func get_world_root() -> Node:
	return character.get_parent()


func play_animation(animation: StringName, seconds: float = 0.4) -> void:
	character.play_action(animation, seconds)


func get_vfx() -> BFVfx:
	return BFVfx.get_default()


func play_sound(id: StringName) -> void:
	BFAudio.get_default().play_at(id, character.global_position)


func get_time() -> BFTimeService:
	return BF.api.time


func shake_camera(strength: float = 0.3) -> void:
	BF.api.camera.shake(strength)
