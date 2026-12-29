extends GutTest
## Health counted in points instead of hearts.

class ModuleModel extends BFHealthModel:
	pass


var _bot: BFBot
var _level: BFLevel
var _hearts: BFHealthModel
var _difficulty: String
var _style: String


func before_each() -> void:
	BF.api = (BFKernel as BFKernelService).api
	_hearts = BFHealthModel.get_default()
	_difficulty = BF.api.config.difficulty
	_style = BF.api.config.health_style
	BF.api.services.replace(&"health_model", BFNumberHealthModel.new(25))
	BF.api.save.new_game(0)
	BF.api.players.join(BFPlayer.KEYBOARD)
	_bot = BFBot.new(get_tree())


func after_each() -> void:
	await _bot.stop()
	if is_instance_valid(_level):
		_level.free()
	BF.api.services.replace(&"health_model", _hearts)
	BF.api.config.difficulty = _difficulty
	BF.api.config.health_style = _style
	BFTestLevel.forget([&"t_one", &"t_two"] as Array[StringName])
	BF.api.content.remove(&"bosses", &"t_boss")
	BF.api.content.remove(&"vehicles", &"t_car")
	BF.api.save.current_slot = -1


func _open(data: BFLevelData = BFTestLevel.data()) -> BFCharacter:
	if not BF.api.content.has_item(&"characters", &"t_one"):
		BFTestLevel.character(&"t_one")
	BFTestLevel.character(&"t_two")
	_level = BFTestLevel.open(get_tree(), data, [&"t_one", &"t_two"])
	await _bot.frames(10)
	return _bot.character()


func _hurt(hero: BFCharacter, hit: BFHit) -> int:
	hero.invulnerable_time = 0.0
	hero.health = hero.get_max_health()
	hero.take_hit(hit)
	return hero.get_max_health() - hero.health


func test_hearts_are_converted() -> void:
	var hero: BFCharacter = await _open()
	assert_eq([hero.health, hero.get_max_health()], [200, 200], "4 hearts")
	assert_eq(_hurt(hero, BFHit.make(null, 2)), 50)
	assert_eq(_hurt(hero, BFHit.make(null, 0)), 0)
	hero.health = 100
	hero.heal(2)
	assert_eq(hero.health, 150)
	hero.lose_health(1)
	assert_eq(hero.health, 125)
	hero.heal(99)
	assert_eq(hero.health, 200)


func test_exact_points_and_difficulty() -> void:
	BFTestLevel.character(&"t_one").health_points = 12345
	var hero: BFCharacter = await _open()
	assert_eq(hero.health, 12345)
	assert_eq(_hurt(hero, BFHit.make(null, 1).with_points(137)), 137)
	BF.api.config.difficulty = "easy"
	assert_eq(_hurt(hero, BFHit.make(null, 1).with_points(150)), 75, "no rounding to half hearts")
	BF.api.config.difficulty = "normal"
	hero.def.weaknesses = [&"ice"] as Array[StringName]
	assert_eq(_hurt(hero, BFHit.make(null, 1, [&"ice"] as Array[StringName]).with_points(10)), 20)
	var hit: BFHit = BFHit.make(null, 1).with_points(100)
	hit.amount += 2
	assert_eq(_hurt(hero, hit), 150, "a bonus of a module is added to exact points")


func test_blows_use_the_points_of_the_weapon() -> void:
	var def: BFCharacterDef = BFTestLevel.character(&"t_one")
	def.melee_points = 33
	var hero: BFCharacter = await _open()
	var combat: BFCombatSystem = BF.service(&"combat")
	assert_eq(combat.make_melee_hit(hero).get_points(25), 33)
	assert_eq(combat.make_melee_hit(hero, 3.0).get_points(25), 99)
	def.melee_points = 0
	assert_eq(combat.make_melee_hit(hero, 3.0).get_points(25), 75)


func test_boss_phases_and_vehicles() -> void:
	var boss_def: BFBossDefinition = BFBossDefinition.new()
	boss_def.id = &"t_boss"
	boss_def.health = 10
	boss_def.health_points = 5000
	var first: BFBossPhase = BFBossPhase.new()
	var second: BFBossPhase = BFBossPhase.new()
	second.at_health = 0.4
	boss_def.phases = [first, second] as Array[BFBossPhase]
	BF.api.content.add(&"bosses", boss_def)
	var data: BFLevelData = BFTestLevel.data()
	data.add(&"core.boss", "boss", Vector3(0, 0, -8), {&"boss": &"t_boss"})
	var hero: BFCharacter = await _open(data)
	hero.is_invincible = true
	var boss: BFBoss = _level.find_object(&"boss") as BFBoss
	boss.start()
	assert_true(await _bot.wait_for(func() -> bool: return boss.state == BFBoss.State.FIGHT, 6.0))
	assert_eq([boss.character.health, boss.character.get_max_health()], [5000, 5000])
	assert_eq(boss.character.min_health, 2000)
	boss.character.lose_units(4000)
	assert_eq(boss.character.health, 2000, "a phase cannot be skipped")
	assert_eq(BFBinding.fill("{boss.health_text}"), "2000 / 5000")
	var car: BFVehicleDef = BFVehicleDef.new()
	assert_eq(BFHealthModel.get_default().get_vehicle_health(car), car.max_hearts * 50)
	car.health_points = 777
	assert_eq(BFHealthModel.get_default().get_vehicle_health(car), 777)


func test_hud_and_editor() -> void:
	var hero: BFCharacter = await _open()
	hero.lose_units(50)
	assert_eq(BFBinding.fill("{player.health_text}"), "150 / 200")
	assert_almost_eq(float(str(BFBinding.read("player.health_share"))), 0.75, 0.001)
	var panel: BFPropertyPanel = autofree(BFPropertyPanel.new()) as BFPropertyPanel
	var count: Array[int] = []
	for style: String in ["hearts", "numbers"]:
		BF.api.config.health_style = style
		panel.show_object(BFVehicleDef.new())
		count.append(panel.get_children().filter(func(node: Node) -> bool: return not node.is_queued_for_deletion()).size())
	assert_eq(count[1] - count[0], 2, "exact points are shown only when they matter")


func test_setting_chooses_the_model() -> void:
	assert_true(_hearts.uses_hearts(), "hearts stay the default")
	var config: BFGameConfig = BFGameConfig.new()
	assert_eq(config.health_style, "hearts")
	assert_true(BFHealthModel.make_for(config).uses_hearts())
	config.health_style = "numbers"
	config.points_per_half_heart = 10
	BFHealthModel.apply_settings(config)
	assert_eq(BFHealthModel.get_default().from_half_hearts(8), 80, "the editor follows at once")
	BF.api.services.replace(&"health_model", ModuleModel.new())
	BFHealthModel.apply_settings(config)
	assert_true(BFHealthModel.get_default() is ModuleModel, "a model from a module stays")
