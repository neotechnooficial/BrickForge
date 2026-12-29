extends GutTest
## The bot plays "Ruins of Rattlebrick" in Story Mode, from the meadow to the crown piece.

var _bot: BFBot


func before_each() -> void:
	BF.api = (BFKernel as BFKernelService).api
	BF.api.save.directory = "user://test_saves_rattle"
	BF.api.save.new_game(0)
	_bot = BFBot.new(get_tree())


func after_each() -> void:
	BFMenus.get_default().close_all()
	await _bot.stop()
	BF.api.save.delete_slot(0)
	BF.api.save.current_slot = -1
	BF.api.save.directory = "user://saves"


func _is_built(name: StringName) -> bool:
	return (BFLevel.current.find_object(name) as BFBuildPile).is_built


func test_courtyard() -> void:
	assert_true(await _bot.open_level(&"ruins_of_rattlebrick"))
	var level: BFLevel = BFLevel.current
	await _bot.walk_to(Vector3(0, 0, -1.6), 0.6)
	assert_gt(level.session.studs, 0)
	await _bot.walk_to(Vector3(2.4, 0, -2.6), 0.6)
	assert_true(await _bot.use(&"winch", _is_built.bind(&"winch")), "winch %s" % _bot.log_lines)
	await _bot.frames(130)
	await _bot.walk_to(Vector3(0, 0, -4.4), 0.4)
	await _bot.walk_to(Vector3(0, 0, -13.0), 0.5)
	assert_gt(_bot.character().global_position.y, -0.5, "crossed the bridge")
	assert_true(await _bot.use(&"gate_wheel", _is_built.bind(&"gate_wheel")), "wheel %s" % _bot.log_lines)
	# One player stands on a pad, the friend is sent to the other one.
	await _bot.walk_to(Vector3(4.0, 0, -21), 0.5)
	await _bot.tap(&"special")
	await _bot.walk_to(Vector3(-5.2, 0, -21), 0.4, 15.0)
	assert_true(await _bot.wait_for(func() -> bool: return level.objectives.get_text().contains("temple"), 6.0), "gate %s" % level.objectives.get_text())
	await _bot.walk_to(Vector3(-0.5, 0, -24), 0.6)
	await _bot.walk_to(Vector3(0, 0, -30.0), 0.4, 6.0)
	assert_true(await _bot.wait_for(func() -> bool: return BFLevel.current != null and BFLevel.current.section == 1, 8.0), "next section")


func test_temple() -> void:
	assert_true(await _bot.open_level(&"ruins_of_rattlebrick", false, {&"section": 1}))
	var level: BFLevel = BFLevel.current
	assert_true(await _bot.swap_to(&"inventor"))
	await _bot.walk_to(Vector3(3.4, 0, 4.7), 0.4)
	await _bot.tap(&"special")
	await _bot.frames(20)
	var game: BFMiniGame = _find_minigame()
	assert_not_null(game, "the terminal starts a mini-game")
	if game != null:
		game.finish(true)
	await _bot.frames(90)
	await _bot.walk_to(Vector3(0, 0, 4.0), 0.5)
	await _bot.walk_to(Vector3(0, 0, -1.6), 0.6)
	await _bot.walk_to(Vector3(-1.4, 0, -5.6), 0.6)
	await _bot.walk_to(Vector3(0, 0, -12.0), 0.6)
	await _bot.tap(&"special")
	assert_true(await _bot.wait_for(func() -> bool: return _bot.character().global_position.y > 4.6 and _bot.character().is_on_floor(), 5.0), "hook %s" % _bot.character().global_position)
	await _bot.walk_to(Vector3(0, 4.8, -17), 0.5)
	await _bot.walk_to(Vector3(0, 4.8, -21), 0.5)
	_bot.character().facing = Vector3.FORWARD
	await _bot.tap(&"special")
	assert_true(await _bot.wait_for(func() -> bool: return level.find_object(&"silver_wall") == null, 4.0), "silver wall")
	await _bot.walk_to(Vector3(0, 4.8, -31), 0.5)
	assert_true(await _bot.wait_for(func() -> bool: return BFLevel.current != null and BFLevel.current.section == 2, 8.0), "next section")


func test_throne_room() -> void:
	assert_true(await _bot.open_level(&"ruins_of_rattlebrick", false, {&"section": 2}))
	var level: BFLevel = BFLevel.current
	_bot.character().is_invincible = true
	await _bot.walk_to(Vector3(0, 0, 2), 0.8, 15.0)
	var king: BFBoss = level.find_object(&"king") as BFBoss
	assert_true(await _bot.wait_for(func() -> bool: return king.state == BFBoss.State.FIGHT, 8.0), "the king appears")
	# Hits the king whenever he can be hurt.
	for index: int in 1200:
		if king.state in [BFBoss.State.BEATEN, BFBoss.State.DEFEATED]:
			break
		king.character.take_hit(BFHit.make(_bot.character(), 4))
		await _bot.frames(5)
	assert_eq(king.state, BFBoss.State.BEATEN, "phase %d, health %d" % [king.phase_index, king.character.health])
	assert_eq(king.phase_index, 2)
	king.start_finisher(_bot.character())
	BFMiniGameHost.get_default().get_game(_bot.character()).finish(true)
	await _bot.frames(200)
	await _bot.walk_to(Vector3(0, 0, -8.6), 0.6)
	await _bot.walk_to(Vector3(0, 0.5, -12.4), 0.5, 6.0)
	assert_true(await _bot.wait_for(func() -> bool: return level.is_finished, 4.0), "%s at %s" % [level.objectives.get_text(), _bot.character().global_position])


func _find_minigame() -> BFMiniGame:
	for node: Node in get_tree().root.find_children("*", "", true, false):
		if node is BFMiniGame:
			return node
	return null
