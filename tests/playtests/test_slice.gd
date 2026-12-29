extends GutTest
## The bot plays the M1 level from start to end.

var _bot: BFBot


func before_each() -> void:
	BF.api = (BFKernel as BFKernelService).api
	BFTestLevel.add_slice()
	BF.api.save.directory = "user://test_saves_slice"
	BF.api.save.new_game(0)
	_bot = BFBot.new(get_tree())


func after_each() -> void:
	BFTestLevel.remove_slice()
	BFMenus.get_default().close_all()
	await _bot.stop()
	BF.api.save.delete_slot(0)
	BF.api.save.current_slot = -1
	BF.api.save.directory = "user://saves"


func test_bot_finishes_the_slice() -> void:
	assert_true(await _bot.open_level(&"slice"), "level opens")
	var level: BFLevel = BFLevel.current
	assert_eq(level.party.size(), 2)
	assert_eq(_bot.character().def.id, &"knight")
	await _bot.frames(30)
	assert_true(await _bot.smash(&"crate"), "smash a crate %s" % _bot.log_lines)
	await _bot.walk_to(Vector3(3, 0, -3.6))
	assert_gt(level.session.studs, 0, "studs are collected")
	assert_true(await _bot.use(&"crank", func() -> bool: return (level.find_object(&"crank") as BFBuildPile).is_built), "build %s" % _bot.log_lines)
	assert_eq(level.objectives.get_text(), "Blow up the silver wall")
	await _bot.frames(80)
	await _bot.walk_to(Vector3(0, 0, -11.5))
	await _bot.tap(&"attack")
	assert_not_null(level.find_object(&"silver_wall"), "melee does not break silver")
	assert_true(await _bot.swap_to(&"inventor"), "swap")
	await _bot.walk_to(Vector3(0, 0, -11.0), 0.6)
	_bot.character().facing = Vector3.FORWARD
	await _bot.tap(&"special")
	assert_true(await _bot.wait_for(func() -> bool: return level.find_object(&"silver_wall") == null, 3.0), "bomb breaks silver")
	await _bot.walk_to(Vector3(-6, 0, -17))
	assert_eq(level.session.get_count(&"core.minikit"), 1, "minikit %s" % _bot.log_lines)
	watch_signals(level)
	await _bot.walk_to(Vector3(0, 0, -22), 0.5)
	assert_true(await _bot.wait_for(func() -> bool: return level.is_finished, 3.0), "level ends")
	assert_signal_emitted(level, "finished")
	assert_true(await _bot.wait_for(func() -> bool: return BFMenus.get_default().get_current() == &"results", 4.0), "results screen")
	var progress: BFProgress = BF.service(&"progress")
	assert_true(progress.get_level(&"slice")["story"])
	assert_gt(progress.get_studs(), 0)
	# Saved to disk and readable again.
	var studs: int = progress.get_studs()
	progress.add_studs(5)
	assert_eq(BF.api.save.load_game(0), OK)
	assert_eq(progress.get_studs(), studs)


func test_falling_costs_studs_and_respawns() -> void:
	assert_true(await _bot.open_level(&"slice"))
	var level: BFLevel = BFLevel.current
	await _bot.frames(40)
	level.session.add_studs(1000)
	var who: BFCharacter = _bot.character()
	var safe: Vector3 = who.safe_position
	who.global_position = Vector3(0, -40, 0)
	await _bot.frames(5)
	assert_false(who.is_alive())
	assert_eq(level.session.studs, 900)
	assert_true(await _bot.wait_for(func() -> bool: return who.is_alive(), 4.0))
	assert_almost_eq(who.global_position, safe, Vector3.ONE * 0.6)
	assert_eq(who.health, who.def.max_hearts * 2)
