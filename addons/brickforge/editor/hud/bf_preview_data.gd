@tool
class_name BFPreviewData
extends RefCounted
## Example values, so the HUD and menus can be designed without a running game.


static func make() -> Dictionary[StringName, Variant]:
	var collectibles: Dictionary = {}
	var found: int = 3
	for id: StringName in BF.api.content.get_ids(&"collectible_types"):
		var type: BFCollectibleType = BFCollectibleType.find(id)
		collectibles[String(id)] = {"count": found, "total": 10, "name": type.display_name, "plural": type.plural_name, "color": type.color, "icon": type.icon}
		found = (found * 2) % 9 + 1
	var party: Array[Dictionary] = []
	for id: StringName in BF.api.content.get_ids(&"characters").slice(0, 3):
		var def: BFCharacterDef = BF.api.content.get_item(&"characters", id) as BFCharacterDef
		party.append({"id": id, "portrait": BFPortraits.get_character(def), "name": def.display_name, "tags": def.tags})
	var first: Dictionary = party[0] if not party.is_empty() else {"id": &"", "portrait": null, "name": "Hero", "tags": []}
	var model: BFHealthModel = BFHealthModel.get_default()
	var health: int = model.from_half_hearts(5)
	var maximum: int = model.from_half_hearts(8)
	return {
		&"player": {
			"id": first["id"], "name": first["name"], "health": health, "max_health": maximum, "health_share": 0.625, "health_text": model.get_text(health, maximum), "is_down": false, "downed_time": 0.0, "has_downed_limit": false, "give_up_share": 0.0, "vehicle": "Rattle Racer", "can_leave_vehicle": true, "leave_vehicle_text": "Get out", "portrait": first["portrait"], "party": party,
			"skin": Color("f2cd37"), "hair": Color("582a12"), "number": 1, "stats": {}, "tags": first["tags"], "studs": 12340,
		},
		&"level": {
			"id": &"level", "name": "Ruins of Rattlebrick", "studs": 12340, "stud_target": 20000, "stud_meter": 0.62, "seconds": 83.0, "free_play": false,
			"objective": "Open the old gate (1/2)", "variables": {},
		},
		&"collectibles": collectibles,
		&"game": {"name": BF.api.config.game_name, "studs": 250000, "gold_bricks": 12, "stud_meter_name": BFEconomySettings.get_current().stud_meter_name},
		&"boss": {"active": true, "name": "King Rattlebones", "share": 0.7, "health_text": model.get_text(roundi(maximum * 3.5), maximum * 5), "pips": PackedFloat32Array([0.33, 0.66])},
		&"arena": {"active": false, "score_1": 2, "score_2": 1, "time": 64},
		&"subtitle": {"text": "Did you hear that rattling?", "speaker": "Tilda"},
		&"loading": {"progress": 0.6},
		&"menu": {
			"values": {
				"focus": "A short explanation.", "can_leave": true,
				"result": {
					"name": "Ruins of Rattlebrick", "studs": 21500, "stud_target": 20000, "minikits": 7, "minikit_total": 10, "gold_bricks": 2,
					"unlocked_text": "Unlocked: Mumblecap", "challenge_text": "Challenges done: 1", "seconds": 412.0,
				},
			},
			"slots": [{"text": "Save 1", "detail": "2026-12-27", "action": ""}, {"text": "Save 2", "detail": "New game", "action": ""}, {"text": "Save 3", "detail": "New game", "action": ""}],
			"levels": [{"text": "Ruins of Rattlebrick", "detail": "Story   60%", "action": ""}, {"text": "Ruins of Rattlebrick", "detail": "Free Play", "action": ""}, {"text": "Sky Docks", "detail": "Locked", "action": "", "disabled": true}],
		},
	}


## Data paths for the menus of the editor, such as "player.health".
static func get_paths() -> PackedStringArray:
	var result: PackedStringArray = PackedStringArray()
	for source: StringName in BFBinding.preview:
		_collect(String(source), BFBinding.preview[source], result, 0)
	for source: StringName in BF.api.hud.get_source_ids():
		if not BFBinding.preview.has(source):
			result.append(String(source))
	result.sort()
	return result


static func _collect(path: String, value: Variant, into: PackedStringArray, depth: int) -> void:
	if value is Dictionary and depth < 4 and not (value as Dictionary).is_empty():
		for key: Variant in value as Dictionary:
			_collect("%s[%s]" % [path, key] if str(key).contains(".") else "%s.%s" % [path, key], (value as Dictionary)[key], into, depth + 1)
	else:
		into.append(path)
