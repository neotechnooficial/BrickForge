@tool
class_name BFLevelBase
extends Node3D
## What level objects can expect from the level they are in.

var is_free_play: bool = false


## Characters controlled by players or partner AI.
func get_party() -> Array[BFCharacter]:
	return []


func find_object(_object_name: StringName) -> BFLevelObject:
	return null


## Places a node in the level that is removed together with it.
func add_effect(node: Node) -> void:
	add_child(node)


## Free Play goes straight to the action.
func skips_cutscenes() -> bool:
	return is_free_play


## Closest living party member.
func get_nearest_character(point: Vector3, max_distance: float = INF) -> BFCharacter:
	var best: BFCharacter = null
	var best_distance: float = max_distance
	for character: BFCharacter in get_party():
		var distance: float = maxf(character.global_position.distance_to(point) - character.reach_bonus, 0.0)
		if character.is_alive() and distance <= best_distance:
			best = character
			best_distance = distance
	return best


## The AI that moves partners, or null.
func get_partner_brain() -> BFPartnerBrain:
	return null


## Creates an object from data. Returns null when the type is unknown.
func spawn_object(_object: BFObjectData) -> BFLevelObject:
	return null


## All living objects by name.
func get_objects() -> Dictionary[StringName, BFLevelObject]:
	return {}


## Characters and vehicles below this height are lost.
func get_kill_height() -> float:
	return -INF
