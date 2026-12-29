extends GutTest

var _bot: BFBot
var _level: BFLevel


func before_each() -> void:
	BF.api = (BFKernel as BFKernelService).api
	BF.api.save.new_game(0)
	BF.api.players.join(BFPlayer.KEYBOARD)
	_bot = BFBot.new(get_tree())
	var power: ExampleTimeFreezeAbility = ExampleTimeFreezeAbility.new()
	power.seconds = 2.0
	BFTestLevel.character(&"t_one", [], [power] as Array[BFAbility])
	BFTestLevel.character(&"t_two")


func after_each() -> void:
	if is_instance_valid(_level):
		_level.free()
	BFTestLevel.forget([&"t_one", &"t_two"] as Array[StringName])
	await _bot.stop()
	BF.api.save.current_slot = -1


func test_enemies_platforms_and_gates_stop() -> void:
	var data: BFLevelData = BFTestLevel.data()
	data.add(&"core.block", "platform", Vector3(3, 1, 0), {&"size": Vector3(2, 0.48, 2), &"move_offset": Vector3(0, 2, 0), &"moves_always": true})
	data.add(&"core.block", "far_platform", Vector3(15, 1, 0), {&"size": Vector3(2, 0.48, 2), &"move_offset": Vector3(0, 2, 0), &"moves_always": true})
	data.add(&"example.time_freeze.clock_gate", "gate", Vector3(0, 0, -4))
	_level = BFTestLevel.open(get_tree(), data, [&"t_one", &"t_two"])
	await _bot.frames(10)
	var foe: BFEnemyDef = BFEnemyDef.new()
	foe.id = &"t_foe"
	var enemy: BFEnemyBrain = BFEnemyBrain.create(foe)
	enemy.enter(_level, Vector3(-4, 0, -3))
	var hero: BFCharacter = _bot.character()
	hero.is_invincible = true
	var gate: ExampleClockGate = _level.find_object(&"gate") as ExampleClockGate
	await _bot.frames(20)
	assert_false(gate.is_open)
	await _bot.tap(&"special")
	await _bot.frames(5)
	var platform: BFLevelObject = _level.find_object(&"platform")
	var places: Array[Vector3] = [enemy.character.global_position, platform.position, _level.find_object(&"far_platform").position]
	await _bot.frames(60)
	assert_eq(enemy.character.global_position, places[0], "The enemy stands still.")
	assert_eq(platform.position, places[1], "The platform stands still.")
	assert_ne(_level.find_object(&"far_platform").position, places[2], "Far away nothing happens.")
	assert_true(gate.is_open)
	assert_lt(gate.position.y, -2.0)
	await _bot.frames(120)
	assert_eq(enemy.character.time_group, &"enemies")
	assert_ne(platform.position, places[1])
	assert_false(gate.is_open, "The gate closes again.")


func test_checker_knows_the_gate() -> void:
	var data: BFLevelData = BFTestLevel.data()
	for side: float in [-1.0, 1.0] as Array[float]:
		data.add(&"core.block", "wall", Vector3(side * 11.0, 0, -8), {&"size": Vector3(19, 5, 0.48)})
	data.add(&"example.time_freeze.clock_gate", "gate", Vector3(0, 0, -8), {&"size": Vector3(3.2, 5, 0.48), &"move_offset": Vector3(0, -5.2, 0)})
	data.add(&"core.level_end", "end", Vector3(0, 0, -14))
	var definition: BFLevelDef = BFLevelDef.new()
	definition.sections = ["memory"]
	definition.story_cast = [&"t_two"]
	assert_false(BFSolver.new(data, self).check(definition).can_finish, "Nobody can stop time.")
	definition.story_cast = [&"t_one", &"t_two"]
	assert_true(BFSolver.new(data, self).check(definition).can_finish)


func test_power_is_offered_in_the_character_editor() -> void:
	assert_true(BF.api.registry.has_entry(&"abilities", &"example.time_freeze.freeze"))
	assert_has(BF.api.content.get_ids(&"ability_tags"), &"time_freeze")
