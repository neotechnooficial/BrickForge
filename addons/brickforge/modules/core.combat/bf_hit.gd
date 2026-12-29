@tool
class_name BFHit
extends RefCounted
## One hit on something.

## Who caused it. Null for traps.
var source: BFCharacter
## Damage in half hearts.
var amount: int = 1
## Exact damage when the game counts health in numbers. 0 converts [member amount].
## Changes of the amount afterwards, for example a bonus of a module, are added.
var points: int = 0:
	set(value):
		points = value
		_points_base = amount
## Ability tags and damage types, such as "explosive" or "heat".
var tags: Array[StringName] = []
var position: Vector3
var knockback: Vector3
var is_heavy: bool = false
var is_projectile: bool = false
## The target stands helpless for this many seconds.
var dazes: float = 0.0
## Used by area hits: throws every target away from the center at this speed.
var pushes_away: float = 0.0

var _points_base: int = 0


static func make(from: BFCharacter, half_hearts: int, hit_tags: Array[StringName] = []) -> BFHit:
	var hit: BFHit = BFHit.new()
	hit.source = from
	hit.amount = half_hearts
	hit.tags = hit_tags
	if from != null and from.is_inside_tree():
		hit.position = from.global_position
	return hit


## Sets the exact damage and returns the hit.
func with_points(exact: int) -> BFHit:
	points = exact
	return self


func get_points(points_per_half_heart: int) -> int:
	return maxi(points + (amount - _points_base) * points_per_half_heart, 0) if points > 0 else amount * points_per_half_heart


## A copy whose amount is in points instead of half hearts.
func in_points(points_per_half_heart: int) -> BFHit:
	var copy: BFHit = BFHit.new()
	for property: StringName in [&"source", &"tags", &"position", &"knockback", &"is_heavy", &"is_projectile", &"dazes", &"pushes_away"] as Array[StringName]:
		copy.set(property, get(property))
	copy.amount = get_points(points_per_half_heart)
	for key: StringName in get_meta_list():
		copy.set_meta(key, get_meta(key))
	return copy
