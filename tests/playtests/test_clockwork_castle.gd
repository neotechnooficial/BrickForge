extends GutTest
## The bot plays "Clockwork Castle" in Story Mode, with the final boss from a module.

var _bot: BFBot


func before_each() -> void:
	BF.api = (BFKernel as BFKernelService).api
	BF.api.save.directory = "user://test_saves_castle"
	BF.api.save.new_game(0)
	_bot = BFBot.new(get_tree())


func after_each() -> void:
	BFMenus.get_default().close_all()
	await _bot.stop()
	BF.api.save.delete_slot(0)
	BF.api.save.current_slot = -1
	BF.api.save.directory = "user://saves"


func _open(section: int) -> BFLevel:
	assert_true(await _bot.open_level(&"clockwork_castle", false, {"section": section}))
	for character: BFCharacter in BFLevel.current.get_party():
		character.is_invincible = true
	return BFLevel.current


func _is_section(section: int) -> bool:
	return BFLevel.current != null and BFLevel.current.section == section


func test_gate() -> void:
	var level: BFLevel = await _open(0)
	await _bot.walk_to(Vector3(0, 0, -1), 0.5)
	assert_true(await _bot.swap_to(&"timekeeper"))
	await _bot.tap(&"special")
	assert_true(await _bot.wait_for(func() -> bool: return (level.find_object(&"first_gate") as BFBlock).is_open, 2.0), "the gate stands still")
	await _bot.frames(50)
	await _bot.walk_to(Vector3(0, 0, -7), 0.5)
	await _bot.walk_to(Vector3(-5.6, 0, -10), 0.4)
	for gear: StringName in [&"gear_a", &"gear_b"] as Array[StringName]:
		var item: BFCarryItem = level.find_object(gear) as BFCarryItem
		await _bot.walk_to(item.global_position, 0.8)
		await _bot.tap(&"special")
		await _bot.frames(15)
		assert_not_null(_bot.character().carried if &"carried" in _bot.character() else item, "carries %s" % gear)
		await _bot.walk_to(Vector3(0, 0, -18.6), 0.5)
		await _bot.tap(&"special")
		await _bot.frames(20)
	assert_true((level.find_object(&"yard_door") as BFBlock).is_open, "both gears are in the lock")
	await _bot.frames(130)
	await _bot.walk_to(Vector3(-2, 0, -21), 0.4)
	await _bot.walk_to(Vector3(0, 0, -23.5), 0.4)
	await _bot.walk_to(Vector3(0, 0, -29.6), 0.5, 6.0)
	assert_true(await _bot.wait_for(_is_section.bind(1), 8.0), "next section")


func test_machine_hall() -> void:
	var level: BFLevel = await _open(1)
	await _bot.walk_to(Vector3(-2.4, 0, 2.8), 0.3)
	for index: int in 3:
		await _bot.wait_for(func() -> bool: return level.find_object([&"piston", &"piston_2", &"piston_3"][index] as StringName).position.y < -0.3, 4.0)
		await _bot.walk_to(Vector3(-2.4 + index * 2.4, 0, 0.0 - index * 4.0), 0.4)
		await _bot.walk_to(Vector3(-1.8 + index * 2.4, 0, -1.2 - index * 4.0), 0.3)
		await _bot.wait_for(func() -> bool: return level.find_object([&"piston", &"piston_2", &"piston_3"][index] as StringName).position.y > 0.2, 4.0)
		await _bot.tap(&"jump")
	await _bot.walk_to(Vector3(1.5, 0, -12.2), 0.6)
	assert_gt(_bot.character().global_position.y, -0.5, "crossed the pit")
	for index: int in 3:
		var dial: BFTurnPiece = level.find_object([&"dial", &"dial_2", &"dial_3"][index] as StringName) as BFTurnPiece
		await _bot.walk_to(dial.global_position + Vector3(0, 0, 1.1), 0.3)
		for turn: int in 4:
			if dial.step != dial.goal_step:
				await _bot.tap(&"special")
				await _bot.frames(20)
	assert_true((level.find_object(&"dial_door") as BFBlock).is_open)
	await _bot.frames(200)
	await _bot.walk_to(Vector3(-1.6, 0, -16.6), 0.4)
	await _bot.walk_to(Vector3(0, 0, -20.5), 0.4)
	assert_true(await _bot.swap_to(&"robot"))
	var game: BFMiniGame = null
	# Guards can push the robot away at the wrong moment. A player presses again.
	for attempt: int in 5:
		await _bot.walk_to(Vector3(-4.4, 0, -27.0), 0.4)
		await _bot.tap(&"special")
		await _bot.frames(20)
		game = BFMiniGameHost.get_default().get_game(_bot.character())
		if game != null:
			break
	assert_not_null(game, "the computer starts a mini-game")
	if game != null:
		game.finish(true)
	await _bot.frames(140)
	await _bot.walk_to(Vector3(0, 0, -28), 0.4)
	await _bot.walk_to(Vector3(0, 0, -33.6), 0.5, 6.0)
	assert_true(await _bot.wait_for(_is_section.bind(2), 8.0), "next section")


func test_clockwork_king_and_the_end() -> void:
	var level: BFLevel = await _open(2)
	await _bot.walk_to(Vector3(0, 0, 11), 0.5)
	var boss: BFBoss = level.find_object(&"king") as BFBoss
	assert_true(await _bot.wait_for(func() -> bool: return boss.state == BFBoss.State.FIGHT, 8.0), "the battle starts")
	for gear: ExampleBossGear in (boss.behavior as ExampleClockworkBehavior).gears.duplicate():
		assert_lt(maxf(absf(gear.global_position.x), absf(gear.global_position.z)), 14.0, "the gears stand inside the hall")
		gear.stop()
	assert_true(await _bot.wait_for(func() -> bool: return boss.phase_index == 1 and boss.state == BFBoss.State.FIGHT, 6.0))
	(level.find_object(&"king_cannon_parts") as BFBuildPile).finish(_bot.character())
	var cannon_hit: BFHit = BFHit.make(_bot.character(), 500, [&"cannon"] as Array[StringName])
	boss.character.invulnerable_time = 0.0
	boss.character.take_hit(cannon_hit)
	assert_true(await _bot.wait_for(func() -> bool: return boss.state == BFBoss.State.BEATEN, 1.0))
	boss.start_finisher(_bot.character())
	BFMiniGameHost.get_default().get_game(_bot.character()).finish(true)
	assert_true(await _bot.wait_for(func() -> bool: return (level.find_object(&"glass") as BFBlock).is_open, 4.0))
	await _bot.frames(320)
	await _bot.walk_to(Vector3(4, 0, 8), 0.6)
	await _bot.walk_to(Vector3(4, 0, -6), 0.6)
	await _bot.walk_to(Vector3(0, 0, -10), 0.5)
	await _bot.tap(&"jump")
	await _bot.walk_to(Vector3(0, 0.48, -13.2), 0.6, 6.0)
	assert_true(await _bot.wait_for(BFCutscenePlayer.get_default().is_playing, 4.0), "the last film %s %s %s" % [_bot.log_lines, _bot.character().global_position, level.objectives.get_text()])
	assert_true(await _bot.wait_for(func() -> bool: return BFMenus.get_default().get_current() == &"results", 16.0), "results")
	assert_true((BF.service(&"progress") as BFProgress).is_unlocked(&"characters", &"timekeeper"))
