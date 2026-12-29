extends GutTest
## Runs in the fresh project only. See tools/fresh_project_test.sh.

var _bot: BFBot


func before_each() -> void:
	BF.api = (BFKernel as BFKernelService).api
	BF.api.save.new_game(0)
	BF.api.players.join(BFPlayer.KEYBOARD)
	_bot = BFBot.new(get_tree())


func after_each() -> void:
	await _bot.stop()
	BF.api.save.delete_slot(0)


func test_modules_run_and_are_locked() -> void:
	var packages: BFModulePackages = BFModulePackages.new()
	for id: StringName in [&"example.leveling", &"example.time_freeze", &"example.clockwork_boss", &"me.lucky_day"] as Array[StringName]:
		var module: BFModule = (BFKernel as BFKernelService).get_module(id)
		assert_not_null(module, String(id))
		if module != null and String(id).begins_with("example"):
			assert_eq(packages.get_lock_state(module.manifest), "same", "%s has the files that were installed" % id)


func test_there_is_no_content_of_the_example_game() -> void:
	assert_eq(BF.api.content.get_ids(&"levels").size(), 0)
	assert_eq(BF.api.content.get_ids(&"characters").size(), 0)


func test_renamed_collectibles_reach_hud_and_menus() -> void:
	var data: BFLevelData = BFTestLevel.data()
	BFTestLevel.character(&"t_one")
	var level: BFLevel = BFTestLevel.open(get_tree(), data, [&"t_one"])
	await _bot.frames(5)
	assert_eq(BFBinding.fill("{collectibles[core.minikit].plural}"), "Blueprints")
	assert_eq(BFBinding.fill("{collectibles[core.gold_brick].name}"), "Sun Stone")
	BFMenus.get_default().values["result"] = {"name": "x", "minikits": 1, "minikit_total": 10, "gold_bricks": 1, "studs": 1, "stud_target": 2}
	BFMenus.get_default().open(&"results")
	await _bot.frames(3)
	var texts: String = ""
	for node: Node in BFMenus.get_default().find_children("*", "Label", true, false):
		texts += (node as Label).text + "\n"
	assert_string_contains(texts, "Blueprints")
	assert_string_contains(texts, "Sun Stones")
	assert_false(texts.contains("Minikit"), texts)
	BFMenus.get_default().close_all()
	level.free()
	BFTestLevel.forget([&"t_one"] as Array[StringName])


func test_prop_from_the_other_project() -> void:
	var data: BFLevelData = BFTestLevel.data()
	var prop: BFPropData = BF.api.content.get_item(&"props", &"lamp_post") as BFPropData
	assert_not_null(prop)
	var object: BFObjectData = BFLevelPlacer.make_prop_object(prop, data, Vector3(2, 0, -3), 0.0)
	data.objects.append(object)
	BFTestLevel.character(&"t_one")
	var level: BFLevel = BFTestLevel.open(get_tree(), data, [&"t_one"])
	await _bot.frames(5)
	assert_true(await _bot.smash(StringName(object.name)), "the lamp breaks here too")
	level.free()
	BFTestLevel.forget([&"t_one"] as Array[StringName])


## The steps of docs/editors/first_game.md, with the same names, places and sizes. Change both together.
func test_the_first_game_tutorial_works() -> void:
	var characters: BFCharacterPage = BFCharacterPage.new()
	add_child_autofree(characters)
	characters.create("Mia")
	characters.add_ability("Grapple hook")
	assert_true(characters.save())
	characters.create("Rex")
	characters.toggle_tag(&"fix")
	assert_true(characters.save())
	assert_eq(BF.api.content.get_ids(&"characters").size(), 2)
	var page: BFLevelPage = BFLevelPage.new()
	add_child_autofree(page)
	page.create_level("My First Level")
	assert_eq(page.definition.story_cast, [&"mia", &"rex"] as Array[StringName], "the first two characters play")
	var data: BFLevelData = page.level
	data.add(&"core.door", "door", Vector3(0, 0, -4), {&"size": Vector3(24, 4, 0.4), &"move_offset": Vector3(0, -4, 0)})
	assert_false(page.check().can_finish, "the door closes the way")
	data.add(&"core.repair_spot", "machine", Vector3(4, 0, 0), {&"opens": [&"door"] as Array[StringName]})
	data.add(&"core.block", "tower", Vector3(-7, 0, 2), {&"size": Vector3(4, 5, 4)})
	data.add(&"core.grapple_point", "hook", Vector3(-7, 5.5, 4.4))
	data.add(&"core.collectible", "minikit", Vector3(-7, 5, 2))
	for index: int in 6:
		data.add(&"core.destructible", "crate_%d" % index, Vector3(-3 + index * 1.2, 0, 6), {&"studs": 200})
	page.definition.stud_target = 1000
	page.definition.minikit_total = 1
	var report: BFSolver.Report = page.check()
	assert_true(report.can_finish)
	assert_has(report.story, "minikit", "Mia gets up to the minikit")
	page.definition.story_cast = [&"rex"] as Array[StringName]
	assert_does_not_have(page.check().story, "minikit", "Rex alone cannot get it")
	page.definition.story_cast = [&"mia", &"rex"] as Array[StringName]
	assert_true(report.studs_story >= 1000, str(report.studs_story))
	assert_eq(report.warnings.size(), 0, "\n".join(report.warnings))
	page.save()
	assert_true(await _bot.open_level(&"my_first_level"))
	await _bot.frames(60)
	await _bot.swap_to(&"rex")
	assert_true(await _bot.use(&"machine", func() -> bool: return (BFLevel.current.find_object(&"door") as BFBlock).is_open), "Rex opens the door")
	await _bot.frames(90)
	assert_true(await _bot.walk_to(Vector3(0, 0, -9.4), 1.0))
	assert_true(await _bot.wait_for(func() -> bool: return BFLevel.current == null or BFLevel.current.is_finished, 12.0), "the level is finished")
	BFMenus.get_default().close_all()
	get_tree().unload_current_scene()
	await _bot.frames(5)
