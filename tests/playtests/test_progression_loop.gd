extends GutTest
## M7 acceptance: Story, Free Play, token, shop, replay and 100% on a small project with two levels.

const IDS: Array[StringName] = [&"p_one", &"p_two"]
const CAST: Array[StringName] = [&"t_a", &"t_b"]

var _bot: BFBot
var _level: BFLevel
var _others: Dictionary[StringName, Dictionary] = {}
var _progress: BFProgress


func before_each() -> void:
	BF.api = (BFKernel as BFKernelService).api
	# Only the content of this test counts for 100%.
	for category: StringName in [&"levels", &"characters", &"vehicles", &"extras", &"quests"] as Array[StringName]:
		_others[category] = {}
		for id: StringName in BF.api.content.get_ids(category):
			_others[category][id] = BF.api.content.get_item(category, id)
			BF.api.content.remove(category, id)
	BF.api.save.new_game(0)
	BF.api.save.current_slot = -1
	_progress = BF.service(&"progress")
	BF.api.players.join(BFPlayer.KEYBOARD)
	_bot = BFBot.new(get_tree())
	BFTestLevel.character(&"t_a")
	BFTestLevel.character(&"t_b")
	var climber: BFCharacterDef = BFTestLevel.character(&"t_climber", [&"t_hook"])
	climber.unlock.kind = BFUnlockRule.Kind.TOKEN
	climber.unlock.price = 300
	for id: StringName in IDS:
		var def: BFLevelDef = BFLevelDef.new()
		def.id = id
		def.display_name = String(id)
		def.sections = ["memory"]
		def.story_cast = CAST
		def.order = IDS.find(id)
		def.stud_target = 200
		def.minikit_total = 1
		if id == &"p_two":
			def.unlock.kind = BFUnlockRule.Kind.STORY
			def.unlock.level = &"p_one"
			var task: BFObjectiveData = BFObjectiveData.new()
			task.id = &"smash_two"
			task.kind = &"core.smash"
			task.amount = 2
			var careful: BFObjectiveData = BFObjectiveData.new()
			careful.id = &"careful"
			careful.kind = &"core.no_defeat"
			def.challenges = [task, careful]
		BF.api.content.add(&"levels", def)
	BFProgress.forget_placed_rewards()


func after_each() -> void:
	if is_instance_valid(_level):
		_level.free()
	for category: StringName in _others:
		for id: StringName in BF.api.content.get_ids(category):
			BF.api.content.remove(category, id)
		for id: StringName in _others[category]:
			BF.api.content.add(category, _others[category][id] as Resource)
	BFProgress.forget_placed_rewards()
	await _bot.stop()


func _make_data(id: StringName) -> BFLevelData:
	var data: BFLevelData = BFTestLevel.data()
	if id == &"p_one":
		data.add(&"core.block", "tower", Vector3(0, 0, -6), {&"size": Vector3(4, 4.8, 4)})
		data.add(&"core.grapple_point", "hook", Vector3(0, 6.5, -4), {&"landing": Vector3(0, -1.5, -1.0), &"required": BFTagRequirement.all([&"t_hook"])})
		data.add(&"core.collectible", "kit", Vector3(0, 4.8, -7))
		data.add(&"core.collectible", "token", Vector3(5, 0, 0), {&"type_id": &"core.token", &"reward": &"t_climber"})
	else:
		data.add(&"core.collectible", "kit", Vector3(5, 0, 0))
		data.add(&"core.destructible", "jar_1", Vector3(-4, 0, 0))
		data.add(&"core.destructible", "jar_2", Vector3(-6, 0, 0))
	return data


func _open(id: StringName, free_play: bool = false) -> void:
	_level = BFLevel.new()
	_level.def = BF.api.content.get_item(&"levels", id) as BFLevelDef
	_level.data = _make_data(id)
	_level.is_free_play = free_play
	BF.api.flow.context = {}
	get_tree().root.add_child(_level)
	await _bot.frames(20)


func _finish() -> void:
	_level.session.add_studs(400)
	_level.complete()
	await _bot.frames(3)
	BFMenus.get_default().close_all()
	_level.free()
	await _bot.frames(2)


func test_full_loop_to_hundred_percent() -> void:
	assert_true(_progress.is_unlocked(&"levels", &"p_one"))
	assert_false(_progress.is_unlocked(&"levels", &"p_two"), "locked until the story of level one")
	# Story: the minikit is out of reach, the token is not.
	await _open(&"p_one")
	await _bot.walk_to(Vector3(5, 0, 0))
	assert_true(_progress.has_token(&"characters", &"t_climber"), "tokens count at once")
	await _finish()
	assert_true(_progress.is_unlocked(&"levels", &"p_two"))
	assert_eq(_progress.get_found_count(&"p_one", &"core.minikit"), 0)
	assert_false(_progress.is_unlocked(&"characters", &"t_climber"), "a token must be paid")
	# Shop.
	assert_eq(BFProgressMenus.list_shop("characters").size(), 1)
	assert_true(_progress.buy(&"characters", &"t_climber"))
	assert_eq(_progress.get_studs(), 100)
	# Free Play with the new character reaches the minikit.
	await _open(&"p_one", true)
	await _bot.walk_to(Vector3(0, 0, -2.5))
	for attempt: int in 4:
		if _bot.character().has_tag(&"t_hook"):
			break
		await _bot.tap(&"swap")
	await _bot.walk_to(Vector3(0, 0, -2.5))
	await _bot.tap(&"special")
	await _bot.wait_for(func() -> bool: return _bot.character().is_on_floor() and _bot.character().global_position.y > 4.0, 4.0)
	await _bot.walk_to(Vector3(0, 4.8, -7))
	await _finish()
	assert_eq(_progress.get_found_count(&"p_one", &"core.minikit"), 1)
	assert_lt(_progress.get_completion(), 1.0)
	# Level two with both challenges.
	await _open(&"p_two")
	(_level.find_object(&"jar_1") as BFDestructible).destroy()
	(_level.find_object(&"jar_2") as BFDestructible).destroy()
	await _bot.walk_to(Vector3(5, 0, 0))
	await _finish()
	assert_eq((_progress.get_level(&"p_two")["challenges"] as Array).size(), 2)
	await _open(&"p_two", true)
	await _finish()
	assert_almost_eq(_progress.get_completion(), 1.0, 0.0001, str(_progress.get_completion_parts()))
	# Story 2, studs 2, minikit sets 2, challenges 2.
	assert_eq(_progress.get_gold_bricks(), 8, str(_progress.get_gold_brick_sources()))


func test_renamed_collectibles_change_hud_and_menus() -> void:
	var before: Resource = BF.api.content.get_item(&"collectible_types", &"core.minikit")
	var renamed: BFCollectibleType = before.duplicate()
	renamed.display_name = "Gear"
	renamed.plural_name = "Gears"
	BF.api.content.add(&"collectible_types", renamed)
	assert_eq(BFBinding.fill("{collectibles[core.minikit].plural}"), "Gears")
	var names: Array = _progress.get_completion_parts().map(func(part: Dictionary) -> String: return part["name"])
	assert_has(names, "Gears")
	BF.api.content.add(&"collectible_types", before)


func test_extras_run_only_when_unlocked() -> void:
	BF.api.content.add(&"extras", BFExtra.make(&"t_x2", "x2", "", &"core.studs", 2.0, 10))
	BF.api.content.add(&"extras", BFExtra.make(&"t_x4", "x4", "", &"core.studs", 4.0, 10))
	var extras: BFExtras = BFExtras.get_default()
	extras.set_active(&"t_x2", true)
	assert_false(extras.is_active(&"t_x2"), "still locked")
	for id: StringName in [&"t_x2", &"t_x4"] as Array[StringName]:
		_progress.unlock(&"extras", id)
		extras.set_active(id, true)
	await _open(&"p_two")
	var economy: BFEconomy = BF.service(&"economy")
	assert_eq(economy.get_multiplier(), 8, "factors are multiplied")
	extras.set_active(&"t_x4", false)
	assert_eq(economy.get_multiplier(), 2)
	_level.free()
	await _bot.frames(3)
	assert_eq(economy.get_multiplier(), 1)


func test_every_extra_effect_runs_and_stops() -> void:
	for id: StringName in BF.api.registry.get_ids(&"extra_effects"):
		BF.api.content.add(&"extras", BFExtra.make(id, String(id), "", id, 2.0, 1))
		_progress.unlock(&"extras", id)
		BFExtras.get_default().set_active(id, true)
	await _open(&"p_two")
	(_level.find_object(&"jar_1") as BFDestructible).destroy()
	await _bot.frames(5)
	assert_true(_bot.character().is_invincible)
	for id: StringName in BF.api.registry.get_ids(&"extra_effects"):
		BFExtras.get_default().set_active(id, false)
	await _bot.frames(3)
	assert_false(_bot.character().is_invincible)
	assert_eq(BFBuildPile.build_speed_factor, 1.0)
	assert_eq(BFAudio.get_default().silliness, 0.0)


func test_codes_maps_and_hints() -> void:
	var settings: BFEconomySettings = BFEconomySettings.make_default()
	var code: BFCheatCode = BFCheatCode.new()
	code.code = "HOOK42"
	code.unlocks = "characters"
	code.id = &"t_climber"
	code.studs = 30000
	settings.codes = [code]
	BF.api.config.module_settings[&"core.collectibles"] = settings
	assert_eq(_progress.use_code("nothing"), "")
	assert_eq(_progress.use_code("hook42"), code.message)
	assert_true(_progress.is_unlocked(&"characters", &"t_climber"))
	_progress.use_code("HOOK42")
	assert_eq(_progress.get_studs(), 30000, "a code works once")
	assert_true(_progress.buy_map(&"p_one"))
	assert_false(_progress.buy_map(&"p_one"))
	assert_eq(_progress.get_studs(), 5000)
	BF.api.config.module_settings.erase(&"core.collectibles")


func test_custom_character_is_saved_as_ids() -> void:
	var custom: BFCustomCharacters = BFCustomCharacters.get_default()
	_progress.unlock_character(&"t_climber")
	var recipe: Dictionary = custom.start_recipe(0)
	recipe["name"] = "Mixed"
	recipe["body"] = "t_climber"
	custom.store(0, recipe)
	var def: BFCharacterDef = BF.api.content.get_item(&"characters", &"custom_1") as BFCharacterDef
	assert_eq(def.display_name, "Mixed")
	assert_has(def.tags, &"t_hook")
	assert_true(_progress.is_character_unlocked(&"custom_1"))
	for value: Variant in custom.get_recipe(0).values():
		assert_true(value is String)
	_progress.data()["custom_characters"]["1"] = "broken"
	custom.refresh()
	assert_false(BF.api.content.has_item(&"characters", &"custom_2"), "a broken slot is empty")
	BF.api.save.new_game(0)
	BF.api.save.current_slot = -1
	custom.refresh()
	assert_false(BF.api.content.has_item(&"characters", &"custom_1"), "gone in a new game")


func test_peril_gold_door_and_trader() -> void:
	_level = BFLevel.new()
	_level.def = BF.api.content.get_item(&"levels", &"p_one") as BFLevelDef
	_level.data = BFTestLevel.data()
	_level.data.add(&"core.peril", "victim", Vector3(3, 0, 0), {&"character": &"t_b"})
	_level.data.add(&"core.gold_door", "door", Vector3(-6, 0, 0), {&"gold_bricks": 1})
	BF.api.flow.context = {}
	get_tree().root.add_child(_level)
	await _bot.frames(10)
	await _bot.walk_to(Vector3(2.0, 0, 0))
	_bot.hold(&"special", true)
	await _bot.wait_for(func() -> bool: return _level.session.get_count(&"core.peril") == 1, 5.0)
	_bot.hold(&"special", false)
	assert_eq(_level.session.get_count(&"core.peril"), 1)
	var door: BFGoldDoor = _level.find_object(&"door") as BFGoldDoor
	assert_false(door.is_affordable())
	_progress.add_gold_brick("test")
	assert_true(door.is_affordable())


func test_defeated_enemies_drop_loot_for_traders() -> void:
	var gear: BFCollectibleType = BFCollectibleType.make(&"t_gear", "Gear", "Gears", Color.WHITE, "crate")
	gear.scope = BFCollectibleType.Scope.LOOT
	BF.api.content.add(&"collectible_types", gear)
	await _open(&"p_two")
	BF.api.events.emit(&"enemy_defeated", {
		&"enemy": null, &"id": &"x", &"loot": {&"t_gear": 3} as Dictionary[StringName, int], &"position": Vector3(0, 0, 3),
	})
	await _bot.frames(25)
	await _bot.walk_to(Vector3(0.7, 0, 3))
	await _bot.frames(10)
	assert_eq(_progress.get_loot(&"t_gear"), 3)
	BF.api.content.remove(&"collectible_types", &"t_gear")
