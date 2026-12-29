@tool
class_name BFMenuActions
extends RefCounted
## Game actions for buttons, and the lists shown by menu screens.

const TITLE_SCENE: String = "res://addons/brickforge/runtime/title.tscn"


static func register(menus: BFMenus, api: BFApi) -> void:
	menus.register_action("slot", _choose_slot)
	menus.register_action("delete_slot", func(argument: String) -> void:
		api.save.delete_slot(argument.to_int())
		menus.refresh())
	menus.register_action("play", func(argument: String) -> void:
		menus.close_all()
		BFLevel.open(StringName(argument)))
	menus.register_action("free_play", func(argument: String) -> void:
		menus.close_all()
		BFLevel.open(StringName(argument), true))
	menus.register_action("leave_level", func(_argument: String) -> void: go_home(true))
	menus.register_action("continue", func(_argument: String) -> void: go_home(false))
	menus.register_action("option", func(argument: String) -> void:
		var pair: PackedStringArray = argument.split("=", true, 1)
		if pair.size() == 2:
			BFOptions.get_default().set_value(pair[0], pair[1]))
	menus.register_action("reset_controls", func(_argument: String) -> void: BFOptions.get_default().reset_controls())
	menus.register_action("leave_player", func(_argument: String) -> void:
		var player: BFPlayer = api.players.get_player(int(menus.values.get("player", 0)))
		menus.close_all()
		if player != null and api.players.get_players().size() > 1:
			api.players.leave(player))
	menus.register_action("title", func(_argument: String) -> void: go_to_title())
	api.hud.register_source(&"menu", _read_menu)
	BFProgressMenus.register(menus, api)


static func go_to_title() -> void:
	BFMenus.get_default().close_all()
	BF.api.flow.go_to(TITLE_SCENE, BFFlowService.State.TITLE)


## Returns to the place between levels. Modules can cancel the event and open something else.
static func go_home(aborted: bool) -> void:
	if aborted:
		BFSuperStory.get_default().cancel()
	BFMenus.get_default().close_all()
	if BF.api.events.emit(&"home_requested", {&"aborted": aborted}).is_cancelled():
		return
	BF.api.flow.go_to(TITLE_SCENE, BFFlowService.State.TITLE, {&"screen": &"level_select"})


static func _choose_slot(argument: String) -> void:
	var slot: int = argument.to_int()
	if BF.api.save.has_slot(slot):
		if BF.api.save.load_game(slot) != OK:
			BFMenus.get_default().values["error"] = BF.api.save.last_error
			BFMenus.get_default().refresh()
			return
	else:
		BF.api.save.new_game(slot)
		BF.api.save.save_game()
	BFMenus.get_default().close_all()
	if BF.api.events.emit(&"home_requested", {&"aborted": false}).is_cancelled():
		return
	BFMenus.get_default().open(&"title")
	BFMenus.get_default().open(&"level_select")


static func _read_menu(_index: int) -> Variant:
	return {"values": BFMenus.get_default().values, "slots": list_slots(), "levels": list_levels()}


static func list_slots() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for slot: int in BF.api.save.slot_count:
		var used: bool = BF.api.save.has_slot(slot)
		result.append({
			"text": "Save %d" % (slot + 1), "detail": BF.api.save.get_saved_at(slot) if used else "New game", "action": "slot:%d" % slot,
		})
	return result


## Story levels in order, then bonus levels. Locked levels say what is missing.
static func list_levels() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var progress: BFProgress = BF.service(&"progress")
	var defs: Array[BFLevelDef] = []
	for id: StringName in BF.api.content.get_ids(&"levels"):
		defs.append(BF.api.content.get_item(&"levels", id) as BFLevelDef)
	defs.sort_custom(func(a: BFLevelDef, b: BFLevelDef) -> bool: return a.order + int(a.is_bonus) * 10000 < b.order + int(b.is_bonus) * 10000)
	for def: BFLevelDef in defs:
		if not progress.is_unlocked(&"levels", def.id):
			result.append({"text": def.display_name, "detail": explain_lock(def.unlock), "disabled": true})
			continue
		var record: Dictionary = progress.get_level(def.id)
		var percent: String = BFBinding.format(progress.get_level_completion(def.id), "percent")
		result.append({"text": def.display_name, "detail": "%s   %s" % ["Bonus" if def.is_bonus else "Story", percent], "action": "play:%s" % def.id, "info": def.description})
		if def.has_free_play and record["story"]:
			result.append({"text": def.display_name, "detail": "Free Play", "action": "free_play:%s" % def.id, "info": def.description})
	if BFSuperStory.is_available():
		result.append({"text": "Super Story", "detail": "All levels in one run", "action": "super_story"})
	return result


static func explain_lock(rule: BFUnlockRule) -> String:
	match rule.kind:
		BFUnlockRule.Kind.GOLD_BRICKS:
			return "%d %s" % [rule.amount, BFCollectibleType.find(&"core.gold_brick").plural_name]
		BFUnlockRule.Kind.STORY:
			var def: BFLevelDef = BF.api.content.get_item(&"levels", rule.level) as BFLevelDef
			return "Finish %s" % (def.display_name if def != null else String(rule.level))
	return "Locked"
