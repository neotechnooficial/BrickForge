@tool
class_name BFSuggest
extends RefCounted
## Suggestions for text fields in property panels.

const TAG_FIELDS: Array[StringName] = [&"tags", &"all_of", &"any_of", &"none_of", &"grants_tags", &"custom_tag", &"needed_tags", &"needed_tag", &"immunities", &"weaknesses", &"melee_tags", &"damage_tags", &"extra_tags", &"tag"]
const OBJECT_FIELDS: Array[StringName] = [&"opens", &"reveals", &"targets", &"target", &"results", &"consumes", &"exit", &"object", &"path_object", &"checkpoints", &"spawns", &"arena_objects", &"follow", &"shows"]
## Field name -> content category.
const CONTENT_FIELDS: Dictionary[StringName, StringName] = {
	&"character": &"characters", &"characters": &"characters", &"story_cast": &"characters", &"unlock_characters": &"characters", &"npc": &"characters",
	&"vehicle": &"vehicles", &"vehicles": &"vehicles", &"alternate": &"vehicles", &"unlock_vehicles": &"vehicles", &"level": &"levels", &"boss": &"bosses", &"enemy": &"enemies", &"minion": &"enemies", &"helper": &"enemies", &"cutscene": &"cutscenes", &"intro": &"cutscenes", &"outro": &"cutscenes",
	&"hud_theme": &"hud_themes", &"contains": &"collectible_types", &"type_id": &"collectible_types", &"collectible": &"collectible_types", &"level_id": &"levels", &"after_level": &"levels",
	&"quest": &"quests", &"extra": &"extras", &"world": &"worlds", &"start_world": &"worlds", &"stage_level": &"levels", &"after_quest": &"quests",
}

## Field name -> registry category.
const REGISTRY_FIELDS: Dictionary[StringName, StringName] = {
	&"body_type": &"body_types", &"melee_style": &"melee_styles", &"animation_style": &"animation_styles", &"partner_behavior": &"partner_behaviors", &"minigame": &"minigames", &"finisher": &"minigames",
}
const SOUND_FIELDS: Array[StringName] = [&"voice_sound", &"footstep_sound", &"engine_sound", &"sound"]
const ACTION_FIELDS: Array[StringName] = [&"fidgets", &"victory", &"animation"]

var level: BFLevelData
## Suggestions of the page, for example socket names: field -> function that returns a PackedStringArray.
var extra: Dictionary[StringName, Callable] = {}


func get_options(field: StringName) -> PackedStringArray:
	var result: PackedStringArray = PackedStringArray()
	if BF.api == null:
		return result
	if extra.has(field):
		return extra[field].call()
	if REGISTRY_FIELDS.has(field):
		return PackedStringArray(BF.api.registry.get_ids(REGISTRY_FIELDS[field]))
	if field == &"input_action":
		return PackedStringArray(([&"special", &"special_alt", &"attack"] as Array[StringName]) + BF.api.input.get_actions())
	if field in SOUND_FIELDS:
		return BFAudio.get_default().get_sound_ids()
	if field in ACTION_FIELDS:
		return PackedStringArray(BFFigurePose.ACTIONS)
	if field == &"music":
		return PackedStringArray(BFComposer.TUNES.keys())
	if field in TAG_FIELDS:
		return PackedStringArray(BF.api.content.get_ids(&"ability_tags"))
	if field in OBJECT_FIELDS and level != null:
		for object: BFObjectData in level.objects:
			result.append(object.name)
		return result
	if CONTENT_FIELDS.has(field):
		result = PackedStringArray(BF.api.content.get_ids(CONTENT_FIELDS[field]))
		if field == &"stage_level":
			result.append_array(PackedStringArray(BF.api.content.get_ids(&"worlds")))
		return result
	if field in [&"prop", &"rebuild_prop"]:
		for id: StringName in BF.api.content.get_ids(&"props"):
			result.append(BF.api.content.get_item(&"props", id).resource_path)
	return result
