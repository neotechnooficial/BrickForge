extends GutTest

var _bot: BFBot
var _level: BFLevel
var _data: BFLevelData


func before_each() -> void:
	BF.api = (BFKernel as BFKernelService).api
	BF.api.save.new_game(0)
	BF.api.players.join(BFPlayer.KEYBOARD)
	_bot = BFBot.new(get_tree())
	BFTestLevel.character(&"t_one", [], [ExampleTimeFreezeAbility.new()] as Array[BFAbility])
	BFTestLevel.character(&"t_two")
	_data = BFTestLevel.data()
	_data.add(&"core.boss", "boss", Vector3(0, 0, -6), {&"boss": &"clockwork_king", &"appears": "start"})


func after_each() -> void:
	if is_instance_valid(_level):
		_level.free()
	BFTestLevel.forget([&"t_one", &"t_two"] as Array[StringName])
	await _bot.stop()
	BF.api.save.current_slot = -1


func _boss() -> BFBoss:
	return _level.find_object(&"boss") as BFBoss


func _open() -> void:
	_level = BFTestLevel.open(get_tree(), _data, [&"t_one", &"t_two"])
	await _bot.frames(5)
	for character: BFCharacter in _level.get_party():
		character.is_invincible = true
	assert_true(await _bot.wait_for(func() -> bool: return _boss().state == BFBoss.State.FIGHT, 6.0))


func test_whole_battle() -> void:
	await _open()
	var boss: BFBoss = _boss()
	var behavior: ExampleClockworkBehavior = boss.behavior as ExampleClockworkBehavior
	var hero: BFCharacter = _bot.character()
	assert_eq(behavior.gears.size(), 3)
	var full: int = boss.character.health
	boss.character.take_hit(BFHit.make(hero, 5))
	assert_eq(boss.character.health, full, "The gears protect it.")
	# One gear with the real power, one with ice, one with an action.
	hero.global_position = behavior.gears[0].global_position + Vector3(1.5, 0.1, 0)
	await _bot.frames(3)
	await _bot.tap(&"special")
	await _bot.frames(5)
	assert_true(behavior.gears[0].is_stopped)
	assert_eq(boss.character.health, full - 4)
	behavior.gears[1]._on_hit(BFHit.make(hero, 1, [&"ice"] as Array[StringName]))
	behavior.gears[2].run_action(&"stop")
	assert_true(await _bot.wait_for(func() -> bool: return boss.phase_index == 1 and boss.state == BFBoss.State.FIGHT, 6.0), "Phase 2")
	var before: int = boss.character.health
	boss.character.invulnerable_time = 0.0
	boss.character.take_hit(BFHit.make(hero, 5))
	assert_eq(boss.character.health, before, "Swords do nothing.")
	var cannon: BFCannon = _level.find_object(&"boss_cannon") as BFCannon
	assert_false(cannon.visible, "First the cannon must be built.")
	(_level.find_object(&"boss_cannon_parts") as BFBuildPile).finish(hero)
	assert_true(cannon.visible)
	for shot: int in 6:
		if boss.state != BFBoss.State.BEATEN:
			assert_true(await _bot.wait_for(func() -> bool: return cannon._wait <= 0.0, 6.0))
			assert_true(await _bot.use(&"boss_cannon", func() -> bool: return cannon._wait > 3.0, 10.0), "Shot %d" % shot)
			await _bot.frames(90)
	assert_eq(boss.state, BFBoss.State.BEATEN)
	boss.start_finisher(hero)
	BFMiniGameHost.get_default().get_game(hero).finish(true)
	await _bot.frames(3)
	assert_eq(boss.state, BFBoss.State.DEFEATED)


func test_logic_nodes() -> void:
	var graph: BFLogicGraph = _data.logic
	var event: int = graph.add(&"example.clockwork_boss.gears_stopped")
	var every: int = graph.add(&"core.set_variable", {&"variable": &"every", &"value": "1"})
	var all: int = graph.add(&"core.set_variable", {&"variable": &"all", &"value": "1"})
	graph.connect_nodes(event, every, 0)
	graph.connect_nodes(event, all, 1)
	var pad: int = graph.add(&"core.object_event", {&"object": &"lever", &"event": &"activated"})
	graph.connect_nodes(pad, graph.add(&"example.clockwork_boss.wind_up", {&"object": &"boss", &"heal": 3}))
	_data.add(&"core.lever", "lever", Vector3(12, 0, 12))
	await _open()
	var boss: BFBoss = _boss()
	var gears: Array[ExampleBossGear] = (boss.behavior as ExampleClockworkBehavior).gears
	gears[0].stop()
	await _bot.frames(2)
	var health: int = boss.character.health
	(_level.find_object(&"lever") as BFInteractable).activate(_bot.character())
	await _bot.frames(2)
	assert_eq(boss.character.health, health + 3)
	assert_eq(int(BF.api.logic.get_variable("level", &"every")), 1)
	assert_eq(int(BF.api.logic.get_variable("level", &"all")), 0)
	gears[1].stop()
	gears[2].stop()
	await _bot.frames(2)
	assert_eq(int(BF.api.logic.get_variable("level", &"every")), 3)
	assert_eq(int(BF.api.logic.get_variable("level", &"all")), 1)


func test_definition_is_valid() -> void:
	var def: BFBossDefinition = BF.api.content.get_item(&"bosses", &"clockwork_king") as BFBossDefinition
	assert_eq(def.get_problems(), PackedStringArray())
