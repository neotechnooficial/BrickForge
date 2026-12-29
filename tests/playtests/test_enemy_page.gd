extends GutTest
## M6: make an enemy and a boss from blocks in the editor, and fight them on the test course.

var _bot: BFBot


func before_each() -> void:
	BF.api = (BFKernel as BFKernelService).api
	BF.api.save.new_game(0)
	BF.api.players.join(BFPlayer.KEYBOARD)
	_bot = BFBot.new(get_tree())


func after_each() -> void:
	BF.api.content.remove(&"enemies", &"t_grumble")
	BF.api.content.remove(&"bosses", &"t_big_grumble")
	BF.api.content.remove(&"levels", &"test_course")
	for file: String in DirAccess.get_files_at("user://test_foes"):
		DirAccess.remove_absolute("user://test_foes/" + file)
	await _bot.stop()
	BF.api.save.directory = "user://saves"
	BF.api.save.current_slot = -1


func _course_is_ready() -> bool:
	return BFLevel.current != null and _bot.character() != null and not BF.api.flow.is_loading()


func test_enemy() -> void:
	var page: BFEnemyPage = BFEnemyPage.new()
	add_child_autofree(page)
	page.folder = "user://test_foes"
	page.create("T Grumble")
	page.use_figure(&"bone_guard")
	page.change(page.get_def(), &"behavior", &"core.spawner")
	assert_eq(page.get_problems().size(), 1, "A spawner needs an enemy to call.")
	page.change(page.get_def(), &"behavior", &"core.melee")
	assert_eq(page.get_problems().size(), 0)
	page.history.undo()
	assert_eq(page.get_def().behavior, &"core.spawner")
	page.history.redo()
	assert_true(page.save())
	var stored: BFEnemyDef = ResourceLoader.load("user://test_foes/t_grumble.tres", "", ResourceLoader.CACHE_MODE_IGNORE) as BFEnemyDef
	assert_eq(stored.figure.id, &"t_grumble")
	assert_eq(BFPlaytest.run_course(stored, "enemy"), OK)
	assert_true(await _bot.wait_for(_course_is_ready, 10.0))
	await _bot.frames(5)
	assert_eq(BFEnemySystem.get_default().brains.size(), 2)


func test_boss_from_blocks() -> void:
	var page: BFBossPage = BFBossPage.new()
	add_child_autofree(page)
	page.folder = "user://test_foes"
	page.create("T Big Grumble")
	var def: BFBossDefinition = page.get_def()
	page.add_phase()
	page.add_phase()
	assert_eq(def.phases.size(), 3)
	assert_almost_eq(def.phases[1].at_health, 0.5, 0.01)
	assert_lt(def.phases[2].at_health, def.phases[1].at_health)
	assert_eq(BFFighterPage.get_attack_choices().size(), BF.api.registry.get_ids(&"enemy_attacks").size())
	page.add_attack(BFVolleyAttack, {&"shots": 9})
	assert_eq(def.phases[2].attacks.size(), 2)
	page.move_phase(-1)
	assert_gt(page.get_problems().size(), 0, "The order of the phases is wrong now.")
	page.history.undo()
	assert_eq(page.get_problems().size(), 0)
	assert_true(page.save())
	var stored: BFBossDefinition = ResourceLoader.load("user://test_foes/t_big_grumble.tres", "", ResourceLoader.CACHE_MODE_IGNORE) as BFBossDefinition
	assert_eq((stored.phases[2].attacks[1] as BFVolleyAttack).shots, 9)
	assert_eq(BFPlaytest.run_course(stored, "boss"), OK)
	assert_true(await _bot.wait_for(_course_is_ready, 10.0))
	assert_true(await _bot.wait_for(func() -> bool: return BFBoss.current != null and BFBoss.current.state == BFBoss.State.FIGHT, 6.0))
