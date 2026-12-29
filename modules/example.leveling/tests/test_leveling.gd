extends GutTest

const MODULE: GDScript = preload("../module.gd")

var _bot: BFBot
var _level: BFLevel


func before_each() -> void:
	BF.api = (BFKernel as BFKernelService).api
	BF.api.save.new_game(0)
	BF.api.players.join(BFPlayer.KEYBOARD)
	_bot = BFBot.new(get_tree())
	BFTestLevel.character(&"t_one")
	BFTestLevel.character(&"t_two")


func after_each() -> void:
	if is_instance_valid(_level):
		_level.free()
	BFTestLevel.forget([&"t_one", &"t_two"] as Array[StringName])
	BF.api.content.remove(&"enemies", &"t_foe")
	await _bot.stop()
	BF.api.save.current_slot = -1


func _module() -> MODULE:
	return (BFKernel as BFKernelService).get_module(&"example.leveling") as MODULE


func test_level_curve() -> void:
	var settings: ExampleLevelingSettings = ExampleLevelingSettings.new()
	assert_eq(settings.level_for_xp(0), 1)
	assert_eq(settings.level_for_xp(49), 1)
	assert_eq(settings.level_for_xp(50), 2)
	assert_eq(settings.level_for_xp(99999999), settings.max_level)
	for level: int in range(2, settings.max_level + 1):
		assert_gt(settings.xp_for_level(level), settings.xp_for_level(level - 1))
	assert_eq(settings.get_bonus_damage(4), 0)
	assert_eq(settings.get_bonus_damage(5), 1)


func test_defeated_enemies_give_experience() -> void:
	var foe: BFEnemyDef = BFEnemyDef.new()
	foe.id = &"t_foe"
	foe.sight = 0.1
	BF.api.content.add(&"enemies", foe)
	var data: BFLevelData = BFTestLevel.data()
	data.add(&"core.enemy", "foe", Vector3(0, 0, -8), {&"enemy": &"t_foe", &"xp_reward": 60})
	_level = BFTestLevel.open(get_tree(), data, [&"t_one", &"t_two"])
	await _bot.frames(10)
	var ups: Array[int] = []
	var listen: Callable = func(event: BFEvent) -> void: ups.append(event.data[&"level"])
	BF.api.events.subscribe(&"example.leveling.level_up", listen)
	var spawn: BFEnemySpawn = _level.find_object(&"foe") as BFEnemySpawn
	var hero: BFCharacter = _bot.character()
	var enemy: BFCharacter = spawn.living[0].character
	enemy.take_hit(BFHit.make(hero, 500))
	BF.api.events.unsubscribe(&"example.leveling.level_up", listen)
	assert_eq(_module().get_xp(hero.def.id), 60)
	assert_eq(hero.get_stat(&"level"), 2)
	assert_eq(ups, [2] as Array[int])
	await _bot.frames(3)
	assert_eq(int(BFBinding.read("leveling.level")), 2)
	assert_eq(get_tree().root.find_children("Experience", "", true, false).size(), 1, "The bar appears without any setup.")


func test_higher_levels_hit_harder() -> void:
	_level = BFTestLevel.open(get_tree(), BFTestLevel.data(), [&"t_one", &"t_two"])
	await _bot.frames(10)
	var hero: BFCharacter = _bot.character()
	_module().add_xp(hero, _module().settings.xp_for_level(5))
	var foe: BFEnemyDef = BFEnemyDef.new()
	foe.id = &"t_foe"
	var brain: BFEnemyBrain = BFEnemyBrain.create(foe)
	brain.enter(_level, Vector3(0, 0, -8))
	var before: int = brain.character.health
	brain.character.take_hit(BFHit.make(hero, 1))
	assert_eq(before - brain.character.health, 2)
