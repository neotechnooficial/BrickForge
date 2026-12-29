@tool
class_name BFTagRequirement
extends Resource
## Who may use something. Empty means everyone.

@export var all_of: Array[StringName] = []
@export var any_of: Array[StringName] = []
@export var none_of: Array[StringName] = []
## Characters that must work together.
@export_range(1, 8) var buddy_count: int = 1
## Different human players that must take part.
@export_range(1, 4) var player_count: int = 1


static func all(tags: Array[StringName]) -> BFTagRequirement:
	var result: BFTagRequirement = BFTagRequirement.new()
	result.all_of = tags
	return result


func is_empty() -> bool:
	return all_of.is_empty() and any_of.is_empty() and none_of.is_empty() and buddy_count <= 1 and player_count <= 1


func matches(tags: Array[StringName]) -> bool:
	for tag: StringName in all_of:
		if tag not in tags:
			return false
	for tag: StringName in none_of:
		if tag in tags:
			return false
	if any_of.is_empty():
		return true
	for tag: StringName in any_of:
		if tag in tags:
			return true
	return false


## Checks tags and counts for a group that works together.
func is_met_by(characters: Array[BFCharacter]) -> bool:
	var fitting: int = 0
	var players: Dictionary[BFPlayer, bool] = {}
	for character: BFCharacter in characters:
		if not matches(character.get_tags()):
			continue
		fitting += 1
		var player: BFPlayer = character.get_player()
		if player != null:
			players[player] = true
	return fitting >= buddy_count and (player_count <= 1 or players.size() >= player_count)


## Tags to show in hints.
func get_hint_tags() -> Array[StringName]:
	return all_of if not all_of.is_empty() else any_of
