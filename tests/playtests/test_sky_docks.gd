extends GutTest
## The bot plays "Sky Docks" in Story Mode.

var _bot: BFBot


func before_each() -> void:
	BF.api = (BFKernel as BFKernelService).api
	BF.api.save.directory = "user://test_saves_docks"
	BF.api.save.new_game(0)
	_bot = BFBot.new(get_tree())


func after_each() -> void:
	BFMenus.get_default().close_all()
	await _bot.stop()
	BF.api.save.delete_slot(0)
	BF.api.save.current_slot = -1
	BF.api.save.directory = "user://saves"


func test_docks() -> void:
	assert_true(await _bot.open_level(&"sky_docks"))
	var level: BFLevel = BFLevel.current
	var ferry: BFBlock = level.find_object(&"ferry") as BFBlock
	await _bot.walk_to(Vector3(0, 0, -4.2), 0.3)
	assert_true(await _bot.wait_for(func() -> bool: return ferry.position.z > -7.0 and ferry._direction < 0.0, 8.0))
	await _bot.walk_to(Vector3(0, 0, -6.8), 0.4)
	assert_true(await _bot.wait_for(func() -> bool: return ferry.position.z < -11.0, 5.0))
	await _bot.walk_to(Vector3(0, 0, -15), 0.5)
	assert_gt(_bot.character().global_position.y, -0.5, "the ferry carries the party")
	for character: BFCharacter in level.get_party():
		character.is_invincible = true
	assert_true(await _bot.swap_to(&"wizard"))
	assert_true(await _bot.use(&"cargo", func() -> bool: return level.objectives.get_text().contains("motor"), 14.0), "cargo %s" % _bot.log_lines)
	assert_true(await _bot.swap_to(&"inventor"))
	assert_true(await _bot.use(&"crane_motor", func() -> bool: return level.objectives.get_text().contains("plane"), 12.0), "motor %s" % _bot.log_lines)
	await _bot.frames(150)
	await _bot.walk_to(Vector3(0, 0, -25.5), 0.4)
	await _bot.walk_to(Vector3(0, 0, -36), 0.5)
	await _bot.walk_to(Vector3(0, 0, -43.6), 0.5, 8.0)
	assert_true(await _bot.wait_for(func() -> bool: return BFLevel.current != null and BFLevel.current.section == 1, 8.0), "next section")


func test_flight() -> void:
	assert_true(await _bot.open_level(&"sky_docks", false, {"section": 1}))
	var level: BFLevel = BFLevel.current
	await _bot.frames(20)
	var plane: BFVehicle = _bot.character().riding as BFVehicle
	assert_not_null(plane)
	assert_true(await _bot.wait_for(func() -> bool: return plane.rail != null, 4.0), "the storm takes the plane")
	_bot.hold(&"attack", true)
	await _bot.frames(600)
	_bot.hold(&"attack", false)
	assert_gt(level.session.studs, 500, "studs lie on the way")
	assert_true(await _bot.wait_for(func() -> bool: return BFLevel.current != null and BFLevel.current.section == 2, 25.0), "the flight ends on the airship")


func test_airship() -> void:
	assert_true(await _bot.open_level(&"sky_docks", false, {"section": 2}))
	var level: BFLevel = BFLevel.current
	for character: BFCharacter in level.get_party():
		character.is_invincible = true
	assert_true(await _bot.swap_to(&"wizard"))
	await _bot.walk_to(Vector3(0, 0, 9), 0.5)
	for side: float in [-1.0, 1.0] as Array[float]:
		for shot: int in 4:
			_bot.character().facing = (Vector3(side * 4.4, 0, 2.4) - Vector3(0, 0, 9)).normalized()
			await _bot.tap(&"special")
			await _bot.frames(45)
	assert_true((level.find_object(&"hatch") as BFBlock).is_open, "both bells rang")
	await _bot.frames(130)
	await _bot.walk_to(Vector3(0, 0, -3), 0.5)
	await _bot.walk_to(Vector3(2, 0, -8), 0.6)
	var mate: BFEnemySpawn = level.find_object(&"first_mate") as BFEnemySpawn
	assert_true(await _bot.wait_for(func() -> bool: return not mate.living.is_empty(), 4.0), "the first mate comes")
	for enemy: BFEnemyBrain in mate.living.duplicate():
		enemy.character.take_hit(BFHit.make(_bot.character(), 500))
	assert_true(await _bot.wait_for(func() -> bool: return (level.find_object(&"cabin") as BFBlock).is_open, 3.0))
	await _bot.frames(300)
	await _bot.walk_to(Vector3(2, 0, -17), 0.6)
	await _bot.walk_to(Vector3(0, 0, -19), 0.4)
	await _bot.walk_to(Vector3(0, 0, -22.4), 0.5, 6.0)
	assert_true(await _bot.wait_for(func() -> bool: return BFMenus.get_default().get_current() == &"results", 8.0), "results")
	var progress: BFProgress = BF.service(&"progress")
	assert_true(progress.is_unlocked(&"characters", &"cloud_pirate"), "Captain Gust joins")
	assert_true(progress.is_unlocked(&"levels", &"clockwork_castle"))
