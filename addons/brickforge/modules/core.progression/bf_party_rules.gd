@tool
class_name BFPartyRules
extends RefCounted
## Chooses the characters of a level. Replaceable service "party_rules".

## Most characters in a Free Play party.
var free_play_size: int = 8


func choose_cast(level: BFLevelDef, free_play: bool) -> Array[StringName]:
	if not free_play:
		return level.story_cast.duplicate()
	return choose_free_play_set((BF.service(&"progress") as BFProgress).get_unlocked_characters(), level.story_cast)


## Picks a small group that has every ability tag the player owns.
func choose_free_play_set(unlocked: Array[StringName], preferred: Array[StringName] = []) -> Array[StringName]:
	var missing: Dictionary[StringName, bool] = {}
	var pool: Dictionary[StringName, Array] = {}
	for id: StringName in unlocked:
		var definition: BFCharacterDef = BF.api.content.get_item(&"characters", id) as BFCharacterDef
		if definition == null:
			continue
		pool[id] = definition.get_all_tags()
		for tag: StringName in pool[id]:
			missing[tag] = true
	var result: Array[StringName] = []
	# Always start with the two story leads, then add whoever covers most of the missing tags.
	for id: StringName in preferred.slice(0, 2):
		if pool.has(id):
			_take(id, pool, missing, result)
	while not missing.is_empty() and result.size() < free_play_size:
		var best: StringName = &""
		var best_count: int = 0
		for id: StringName in pool:
			var count: int = 0
			for tag: StringName in pool[id]:
				count += int(missing.has(tag))
			if count > best_count:
				best = id
				best_count = count
		_take(best, pool, missing, result)
	for id: StringName in pool.keys():
		if result.size() >= 2:
			break
		_take(id, pool, missing, result)
	return result


func _take(id: StringName, pool: Dictionary[StringName, Array], missing: Dictionary[StringName, bool], result: Array[StringName]) -> void:
	for tag: StringName in pool[id]:
		missing.erase(tag)
	pool.erase(id)
	result.append(id)
