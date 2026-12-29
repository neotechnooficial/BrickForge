extends GutTest
## The bot lives a day in the town of the example game.

var _bot: BFBot


func before_each() -> void:
	BF.api = (BFKernel as BFKernelService).api
	BF.api.save.directory = "user://test_saves_town"
	BF.api.save.new_game(0)
	_bot = BFBot.new(get_tree())
	# The film has its own test.
	BFTravel.get_flags()["intro_crownhaven"] = true


func after_each() -> void:
	BFMenus.get_default().close_all()
	BFDialoguePlayer.get_default().stop()
	await _bot.stop()
	BF.api.save.delete_slot(0)
	BF.api.save.current_slot = -1
	BF.api.save.directory = "user://saves"


func _enter() -> BFWorld:
	assert_eq(BFWorld.open_world(&"crownhaven"), OK)
	assert_true(await _bot.wait_for(func() -> bool: return BFWorld.is_in_world() and not BF.api.flow.is_loading(), 15.0))
	await _bot.frames(10)
	return BFLevel.current as BFWorld


func _get_state(quest: StringName) -> String:
	return BFQuests.get_default().get_state(quest)


func _talk(name: StringName) -> void:
	var npc: BFNpc = BFLevel.current.find_object(name) as BFNpc
	await _bot.walk_to(npc.actor.global_position, 1.4)
	await _bot.tap(&"special")
	await _bot.frames(5)


func _is_done(quest: StringName) -> Callable:
	return func() -> bool: return _get_state(quest) == "done"


func _is_active(quest: StringName) -> Callable:
	return func() -> bool: return _get_state(quest) == "active"


func test_film_plays_once() -> void:
	BFTravel.get_flags().erase("intro_crownhaven")
	await _enter()
	assert_true(BFCutscenePlayer.get_default().is_playing())
	BFCutscenePlayer.get_default().stop(true)
	assert_false((BFLevel.current as BFWorld).wants_intro())


func test_loaves_and_farm() -> void:
	var world: BFWorld = await _enter()
	world.travel_to(Vector3(-8, 0.1, 14.8))
	await _talk(&"baker")
	assert_true(await _bot.wait_for(_is_active(&"lost_loaves"), 14.0), "Berta asks")
	for loaf: StringName in [&"loaf_a", &"loaf_b", &"loaf_c"] as Array[StringName]:
		var item: BFLevelObject = world.find_object(loaf)
		world.travel_to(item.global_position + Vector3(0, 0.1, 2.4))
		await _bot.walk_to(item.global_position, 0.4, 5.0)
		await _bot.frames(5)
	assert_eq(_get_state(&"lost_loaves"), "ready", world.get_objective_text())
	world.travel_to(Vector3(-8, 0.1, 14.8))
	await _talk(&"baker")
	assert_true(await _bot.wait_for(_is_done(&"lost_loaves"), 10.0))
	assert_eq((BF.service(&"progress") as BFProgress).get_gold_bricks(), 1)
	# The farm: enemies appear only during the quest.
	var raid: BFEnemySpawn = world.find_object(&"farm_raid") as BFEnemySpawn
	world.travel_to(Vector3(-42, 0.1, 8))
	await _bot.frames(30)
	assert_eq(raid.living.size(), 0, "a quiet farm")
	await _talk(&"farmer")
	assert_true(await _bot.wait_for(_is_active(&"farm_trouble"), 14.0))
	assert_true(await _bot.wait_for(func() -> bool: return raid.living.size() == 5, 6.0), "the rattlers dance")
	for enemy: BFEnemyBrain in raid.living.duplicate():
		enemy.character.take_hit(BFHit.make(_bot.character(), 500))
	await _bot.frames(5)
	assert_eq(_get_state(&"farm_trouble"), "ready")


func test_grandpa_and_the_picture() -> void:
	var world: BFWorld = await _enter()
	world.travel_to(Vector3(14, 0.1, 13.4))
	await _talk(&"grandpa")
	assert_true(await _bot.wait_for(_is_active(&"grandpas_walk"), 14.0))
	await _bot.walk_to(Vector3(10.6, 0, 16), 0.8)
	await _bot.walk_to(Vector3(10.6, 0, 27), 0.8)
	await _bot.walk_to(Vector3(15, 0, 34.8), 0.8)
	assert_true(await _bot.wait_for(_is_done(&"grandpas_walk"), 12.0), "Grandpa sees the sea %s %s %s" % [_bot.log_lines, (world.find_object(&"grandpa") as BFNpc).actor.global_position, _bot.character().global_position])
	world.travel_to(Vector3(6, 0.2, -4))
	await _talk(&"painter")
	assert_true(await _bot.wait_for(_is_active(&"say_cheese"), 14.0))
	# Up the hill, step by step.
	world.travel_to(Vector3(48, 0.1, -36))
	for step: int in 4:
		await _bot.walk_to(Vector3(48, 0, -37.4 - step * 1.6), 0.3, 3.0)
		_bot.hold(&"move_up", true)
		await _bot.tap(&"jump", 20)
		await _bot.frames(30)
		_bot.hold(&"move_up", false)
	assert_gt(_bot.character().global_position.y, 4.0, "on top of the hill")
	assert_true(await _bot.use(&"lookout", func() -> bool: return _get_state(&"say_cheese") == "ready", 8.0), str(_bot.log_lines))


func test_race() -> void:
	var world: BFWorld = await _enter()
	world.travel_to(Vector3(8, 0.1, 36))
	assert_true(await _bot.use(&"garage", func() -> bool: return world.find_object(&"garage_vehicle") != null, 8.0))
	var car: BFVehicle = world.find_object(&"garage_vehicle") as BFVehicle
	var race: BFRace = world.find_object(&"grand_prix") as BFRace
	race.start(_bot.character().get_player())
	car.board(_bot.character())
	assert_eq(_bot.character().riding, car)
	watch_signals(race)
	for id: StringName in race.checkpoints:
		var gate: BFRaceGate = world.find_object(id) as BFRaceGate
		assert_true(await _bot.walk_to(gate.global_position, 2.6, 25.0) or race.gate > race.checkpoints.find(id), "gate %s" % id)
	assert_true(await _bot.wait_for(func() -> bool: return BFRace.current == null, 5.0))
	assert_signal_emitted(race, "triggered")
	assert_eq((BF.service(&"progress") as BFProgress).get_gold_bricks(), 1, "a gold brick for the winner")


func test_doors_boat_and_travel() -> void:
	var world: BFWorld = await _enter()
	assert_true((world.find_object(&"door_ruins") as BFLevelDoor).is_open())
	assert_false((world.find_object(&"door_docks") as BFLevelDoor).is_open(), "first the ruins")
	world.travel_to(Vector3(19.5, 0.1, 48))
	assert_true(await _bot.use(&"boat_pad", func() -> bool: return world.find_object(&"boat_pad_vehicle") != null, 8.0))
	await _bot.frames(60)
	var boat: BFVehicle = world.find_object(&"boat_pad_vehicle") as BFVehicle
	assert_between(boat.body.global_position.y, -1.6, 0.4, "the boat swims")
	world.travel_to(Vector3(-11, 0.1, -28))
	assert_true(await _bot.use(&"door_ruins", func() -> bool: return BFLevel.current != null and BFLevel.current.def.id == &"ruins_of_rattlebrick", 12.0))


func test_whole_game_can_be_unlocked() -> void:
	# Enough gold bricks for the vault and the Little Comet.
	var total: int = 0
	for id: StringName in BF.api.content.get_ids(&"levels"):
		var def: BFLevelDef = BF.api.content.get_item(&"levels", id) as BFLevelDef
		total += def.gold_bricks_for_story + def.gold_bricks_for_studs + 1
	total += BF.api.content.get_ids(&"quests").size()
	assert_eq(BF.api.content.get_ids(&"levels").size(), 3)
	assert_eq(BF.api.content.get_ids(&"quests").size(), 4)
	assert_gte(total + 4, 10)
	assert_gte(BFProgress.list_ids(&"characters").size(), 8)
	assert_does_not_have(BFProgress.list_ids(&"characters"), &"baker", "townspeople are not for sale")
