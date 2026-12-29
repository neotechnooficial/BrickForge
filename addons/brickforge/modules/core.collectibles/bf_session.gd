@tool
class_name BFSession
extends RefCounted
## Progress inside the level that is being played. Nothing here is saved until the level ends.

static var current: BFSession

var level_id: StringName
var is_free_play: bool = false
var stud_target: int = 0
## Studs of the whole team.
var studs: int = 0
## Player slot -> studs, used when studs are not shared.
var studs_by_player: Dictionary[int, int] = {}
## Collectible type -> keys found in this run.
var found: Dictionary[StringName, Array] = {}
## Collectible type -> number placed in the level.
var totals: Dictionary[StringName, int] = {}
## Keys that were already found in earlier runs.
var found_before: Dictionary[StringName, Array] = {}
var seconds: float = 0.0
var deaths: int = 0
## Ids of the challenges done in this run.
var challenges: Array[String] = []
## Free values for challenges and the Logic Graph.
var variables: Dictionary[StringName, Variant] = {}


func add_studs(value: int, player_index: int = 0) -> void:
	studs = maxi(studs + value, 0)
	studs_by_player[player_index] = maxi(studs_by_player.get(player_index, 0) + value, 0)
	if stud_target > 0 and studs >= stud_target and not variables.has(&"stud_meter"):
		variables[&"stud_meter"] = true
		BF.api.events.emit(&"stud_target_reached", {&"studs": studs})


func collect(type_id: StringName, key: String) -> bool:
	var keys: Array = found.get_or_add(type_id, [])
	if key in keys:
		return false
	keys.append(key)
	return true


func is_known(type_id: StringName, key: String) -> bool:
	return key in found_before.get(type_id, []) or key in found.get(type_id, [])


## Everything found in this level, now or before.
func get_count(type_id: StringName) -> int:
	var keys: Dictionary[String, bool] = {}
	for key: String in found_before.get(type_id, []):
		keys[key] = true
	for key: String in found.get(type_id, []):
		keys[key] = true
	return keys.size()


func get_total(type_id: StringName) -> int:
	return totals.get(type_id, 0)


func get_stud_meter() -> float:
	return clampf(float(studs) / stud_target, 0.0, 1.0) if stud_target > 0 else 0.0
