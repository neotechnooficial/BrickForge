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
