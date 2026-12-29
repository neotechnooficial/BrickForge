extends GutTest
## Worlds: streaming, quests, races, fast travel, level doors and cutscenes, played with real input.

const SECTION: String = "user://test_world_a.tres"

var _bot: BFBot


func before_each() -> void:
	BF.api = (BFKernel as BFKernelService).api
	BFTestLevel.add_slice()
	BF.api.save.new_game(0)
	BF.api.save.current_slot = -1
	_bot = BFBot.new(get_tree())
	BF.api.content.add(&"worlds", _make_world())
	for quest: BFQuest in _make_quests():
		BF.api.content.add(&"quests", quest)
	BF.api.content.add(&"cutscenes", _make_cutscene())


func after_each() -> void:
	BFTestLevel.remove_slice()
	BFMenus.get_default().close_all()
	BFDialoguePlayer.get_default().stop()
	BF.api.config.module_settings.erase(&"core.world")
	await _bot.stop()
	BF.api.content.remove(&"worlds", &"test_world")
	for id: StringName in [&"fetch", &"escort", &"hurry"] as Array[StringName]:
		BF.api.content.remove(&"quests", id)
	BF.api.content.remove(&"cutscenes", &"test_film")
	DirAccess.remove_absolute(SECTION)


func _make_world() -> BFWorldDef:
	var data: BFLevelData = BFLevelData.new()
	data.id = &"test_world_a"
	data.add(&"core.block", "ground", Vector3(0, -0.48, 0), {&"size": Vector3(500, 0.48, 500)})
	data.add(&"core.start", "start", Vector3(0, 0, 0))
	data.add(&"core.travel_point", "square", Vector3(0, 0, -4), {&"title": "Square"})
	data.add(&"core.travel_point", "harbor", Vector3(150, 0, 0), {&"title": "Harbor"})
	data.add(&"core.npc", "baker", Vector3(5, 0, 0), {&"character": &"explorer", &"quest": &"fetch"})
	data.add(&"core.npc", "cat", Vector3(-5, 0, 0), {&"character": &"robot", &"quest": &"escort"})
	data.add(&"core.quest_item", "bread_a", Vector3(8, 0, 4))
	data.add(&"core.quest_item", "bread_b", Vector3(8, 0, 7))
	data.add(&"core.photo_spot", "basket", Vector3(-12, 0, 0))
	data.add(&"core.level_door", "door", Vector3(0, 0, 12), {&"level_id": &"slice"}, 180.0)
	data.add(&"core.race", "race", Vector3(-4, 0, 8), {&"checkpoints": [&"gate_a", &"gate_b"] as Array[StringName], &"time_limit": 30.0})
	data.add(&"core.race_gate", "gate_a", Vector3(-10, 0, 8))
	data.add(&"core.race_gate", "gate_b", Vector3(-16, 0, 8))
	data.add(&"core.collectible", "brick", Vector3(3, 0, 8), {&"type_id": &"core.gold_brick"})
	for index: int in 40:
		data.add(&"core.destructible", "far_crate", Vector3(150 + index % 8 * 2, 0, 10 + index / 8 * 2))
	ResourceSaver.save(data, SECTION)
	var world: BFWorldDef = BFWorldDef.new()
	world.id = &"test_world"
	world.sections = [SECTION]
	world.story_cast = [&"knight", &"inventor"]
	world.is_open_world = true
	world.day_minutes = 1.0
	return world


func _make_quests() -> Array[BFQuest]:
	var fetch: BFQuest = BFQuest.new()
	fetch.id = &"fetch"
	fetch.world = &"test_world"
	fetch.start_lines = [BFDialogueLine.make("My bread is gone!")]
	fetch.thanks_lines = [BFDialogueLine.make("Thank you!")]
	fetch.shows = [&"bread_a", &"bread_b"]
	fetch.unlock_vehicles = [&"clover"]
	var find: BFObjectiveData = BFObjectiveData.new()
	find.target = &"bread_*"
	find.event = &"collected"
	find.amount = 2
	fetch.objectives = [find]
	var escort: BFQuest = BFQuest.new()
	escort.id = &"escort"
	escort.world = &"test_world"
	escort.returns_to_giver = false
	var walk: BFObjectiveData = BFObjectiveData.new()
	walk.kind = &"core.escort"
	walk.target = &"cat"
	walk.event = &"basket"
	escort.objectives = [walk]
	var hurry: BFQuest = BFQuest.new()
	hurry.id = &"hurry"
	hurry.world = &"test_world"
	hurry.time_limit = 1.0
	hurry.objectives = [walk.duplicate() as BFObjectiveData]
	hurry.objectives[0].kind = &"core.talk"
	return [fetch, escort, hurry]


func _make_cutscene() -> BFCutscene:
	var film: BFCutscene = BFCutscene.new()
	film.id = &"test_film"
	for entry: Array in [["camera", "Camera"], ["actor", "Hero"], ["subtitle", "Text"], ["fade", "Fade"], ["event", "Events"]]:
		var track: BFCutsceneTrack = BFCutsceneTrack.new()
		track.kind = entry[0]
		track.title = entry[1]
		track.character = &"knight"
		var clip: BFCutsceneClip = BFCutsceneClip.new()
		clip.from = Vector3(0, 0, 0)
		clip.to = Vector3(4, 0, 0)
		clip.text = "Hello"
		clip.follow = "Hero" if track.kind == "camera" else ""
		clip.start = 1.5 if track.kind == "event" else 0.0
		clip.signal_name = &"film_event"
		track.clips = [clip]
		film.tracks.append(track)
	return film


func _enter() -> BFWorld:
	assert_eq(BFWorld.open_world(&"test_world"), OK)
	assert_true(await _bot.wait_for(func() -> bool: return BFWorld.is_in_world() and not BF.api.flow.is_loading(), 15.0))
	await _bot.frames(10)
	return BFLevel.current as BFWorld


func _talk(name: StringName) -> void:
	var npc: BFNpc = BFLevel.current.find_object(name) as BFNpc
	await _bot.walk_to(npc.actor.global_position, 1.3)
	await _bot.tap(&"special")
	await _bot.frames(5)


func test_fetch_quest_and_streaming() -> void:
	var world: BFWorld = await _enter()
	assert_eq(BF.api.flow.state, BFFlowService.State.HUB)
	assert_null(world.find_object(&"far_crate"), "far away things do not exist")
	assert_false(world.find_object(&"bread_a").visible, "quest items wait for the quest")
	await _talk(&"baker")
	assert_eq(BFHud.subtitle.get("text"), "My bread is gone!")
	assert_true(await _bot.wait_for(func() -> bool: return BFQuests.get_default().get_state(&"fetch") == "active", 6.0))
	assert_true(await _bot.walk_to(Vector3(8, 0, 4)))
	assert_string_contains(world.get_objective_text(), "(1/2)")
	assert_true(await _bot.walk_to(Vector3(8, 0, 7)))
	await _bot.frames(5)
	assert_eq(BFQuests.get_default().get_state(&"fetch"), "ready")
	await _talk(&"baker")
	assert_true(await _bot.wait_for(func() -> bool: return BFQuests.get_default().get_state(&"fetch") == "done", 6.0))
	var progress: BFProgress = BF.service(&"progress")
	assert_eq(progress.get_gold_bricks(), 1)
	assert_true(progress.is_unlocked(&"vehicles", &"clover"))
	assert_gte(progress.get_studs(), 2000)
	# Fast travel creates the harbor and forgets the square.
	BFTravel.discover(&"test_world", &"harbor")
	assert_eq(BFTravel.list_places().filter(func(place: Dictionary) -> bool: return not place["disabled"]).size(), 2)
	BFTravel.travel("harbor")
	await _bot.frames(30)
	assert_almost_eq(_bot.character().global_position.x, 150.0, 4.0)
	assert_not_null(world.find_object(&"far_crate"))
	BFTravel.travel("square")
	await _bot.frames(10)
	assert_null(world.find_object(&"far_crate"))


func test_escort_and_failed_quest() -> void:
	var world: BFWorld = await _enter()
	BFQuests.get_default().start(&"escort")
	await _bot.walk_to(Vector3(-13, 0, 0))
	assert_true(await _bot.wait_for(func() -> bool: return BFQuests.get_default().get_state(&"escort") == "done", 8.0))
	assert_almost_eq((world.find_object(&"cat") as BFNpc).actor.global_position.x, -11.0, 3.5)
	BFQuests.get_default().start(&"hurry")
	await _bot.frames(80)
	assert_eq(BFQuests.get_default().get_state(&"hurry"), "", "too slow, but it can be tried again")
	assert_true(BFQuests.get_default().is_available(&"hurry"))


func test_race_and_gold_brick() -> void:
	await _enter()
	await _bot.walk_to(Vector3(3, 0, 8))
	assert_true(await _bot.wait_for(func() -> bool: return (BF.service(&"progress") as BFProgress).get_gold_bricks() == 1, 3.0), "finds are kept at once")
	await _bot.walk_to(Vector3(-4, 0, 8))
	await _bot.tap(&"special")
	assert_not_null(BFRace.current)
	assert_eq(BFBinding.read("race.gates", 0), 2)
	await _bot.frames(190)
	await _bot.walk_to(Vector3(-10, 0, 8))
	await _bot.walk_to(Vector3(-16, 0, 8))
	assert_true(await _bot.wait_for(func() -> bool: return BFRace.current == null, 2.0))
	assert_eq((BF.service(&"progress") as BFProgress).get_gold_bricks(), 2)


func test_door_and_way_back() -> void:
	var settings: BFWorldSettings = BFWorldSettings.new()
	settings.start_world = &"test_world"
	BF.api.config.module_settings[&"core.world"] = settings
	BFMenuActions.go_home(false)
	assert_true(await _bot.wait_for(func() -> bool: return BFWorld.is_in_world() and not BF.api.flow.is_loading(), 15.0), "a new game starts in the world")
	await _bot.frames(5)
	await _bot.walk_to(Vector3(0, 0, 10.6))
	await _bot.tap(&"special")
	assert_true(await _bot.wait_for(func() -> bool: return BFLevel.current != null and not BFWorld.is_in_world() and not BF.api.flow.is_loading(), 15.0))
	assert_eq(BFLevel.current.def.id, &"slice")
	BFMenuActions.go_home(false)
	assert_true(await _bot.wait_for(func() -> bool: return BFWorld.is_in_world() and not BF.api.flow.is_loading(), 15.0))
	await _bot.frames(5)
	assert_almost_eq(_bot.character().global_position.z, 9.4, 1.5, "in front of the door")


func test_cutscene_plays_skips_and_cleans_up() -> void:
	var world: BFWorld = await _enter()
	var player: BFCutscenePlayer = BFCutscenePlayer.get_default()
	var signals: Array[String] = []
	var listener: Callable = func(event: BFEvent) -> void: signals.append(String(event.data[&"name"]))
	BF.api.events.subscribe(&"cutscene_event", listener)
	assert_true(player.play(&"test_film", world))
	await _bot.frames(30)
	assert_false(_bot.character().visible, "actors take the place of the party")
	assert_eq(BFHud.subtitle.get("text"), "Hello")
	assert_true(player.stage.camera.current)
	assert_gt(player.stage.get_actor("Hero").position.x, 0.2)
	_bot.hold(&"jump", true)
	assert_true(await _bot.wait_for(func() -> bool: return not player.is_playing(), 2.0))
	_bot.hold(&"jump", false)
	assert_eq(signals, ["film_event"] as Array[String], "skipping still runs the events, once")
	assert_true(_bot.character().visible)
	assert_true(world.camera.current)
	assert_eq(BF.api.time.get_group_scale(&"characters"), 1.0)
	# Closing the level in the middle leaves nothing behind.
	player.play(&"test_film", world)
	await _bot.frames(5)
	await _bot.stop()
	assert_false(player.is_playing())
	assert_eq(BF.api.time.get_group_scale(&"characters"), 1.0)
	BF.api.events.unsubscribe(&"cutscene_event", listener)


func test_day_and_night() -> void:
	var world: BFWorld = await _enter()
	world.day.show_hour(12.0)
	var noon: float = world.day._sun.light_energy
	world.day.show_hour(23.0)
	assert_lt(world.day._sun.light_energy, noon)
