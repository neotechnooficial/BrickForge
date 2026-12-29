extends GutTest
## Combat moves, damage types, carrying, enemies and lives.

var _bot: BFBot
var _level: BFLevel
var _data: BFLevelData
var _events: Array[StringName] = []


func before_each() -> void:
	BF.api = (BFKernel as BFKernelService).api
	BF.api.save.new_game(0)
	BF.api.players.join(BFPlayer.KEYBOARD)
	_bot = BFBot.new(get_tree())
	_data = BFTestLevel.data()
	_events.clear()
	BFTestLevel.character(&"t_hero")


func after_each() -> void:
	BF.api.config.death_mode = "classic"
	BF.api.config.difficulty = "normal"
	if is_instance_valid(_level):
		_level.free()
	BFTestLevel.forget([&"t_hero", &"t_other"] as Array[StringName])
	for id: StringName in BF.api.content.get_ids(&"enemies"):
		if String(id).begins_with("t_"):
			BF.api.content.remove(&"enemies", id)
	await _bot.stop()
	BF.api.save.current_slot = -1


func _enemy(id: StringName, behavior: StringName, hearts: int = 2) -> BFEnemyDef:
	var def: BFEnemyDef = BFEnemyDef.new()
	def.id = id
	def.behavior = behavior
	def.figure.id = id
	def.figure.max_hearts = hearts
	BF.api.content.add(&"enemies", def)
	return def


func _place(id: StringName, at: Vector3, values: Dictionary = {}) -> void:
	values[&"enemy"] = id
	_data.add(&"core.enemy", String(id), at, values)


func _open(cast: Array[StringName] = [&"t_hero"]) -> void:
	_level = BFTestLevel.open(get_tree(), _data, cast)
	await _bot.frames(20)


func _brain(object_name: StringName) -> BFEnemyBrain:
	var place: BFEnemySpawn = _level.find_object(object_name) as BFEnemySpawn
	return place.living[0] if not place.living.is_empty() else null


## An enemy that only stands there.
func _dummy(at: Vector3, hearts: int = 10) -> BFCharacter:
	_enemy(&"t_dummy", &"core.melee", hearts)
	_place(&"t_dummy", at)
	await _open()
	_brain(&"t_dummy").is_active = false
	_brain(&"t_dummy").character.intent.clear()
	_brain(&"t_dummy").character.velocity = Vector3.ZERO
	_brain(&"t_dummy").character.global_position = at
	_bot.character().face_towards(_brain(&"t_dummy").character.global_position)
	return _brain(&"t_dummy").character


func test_charged_attack_dazes_and_finisher_defeats() -> void:
	var enemy: BFCharacter = await _dummy(Vector3(0, 0, -1.4), 30)
	await _bot.tap(&"attack", 45)
	await _bot.frames(4)
	assert_gt(enemy.dazed_time, 0.0, "A charged attack dazes.")
	assert_true(enemy.is_alive())
	await _bot.frames(45)
	watch_signals(_level.find_object(&"t_dummy"))
	await _bot.tap(&"attack")
	await _bot.frames(5)
	assert_false(is_instance_valid(enemy) and enemy.is_alive(), "One blow finishes a dazed enemy.")
	assert_eq((_level.find_object(&"t_dummy") as BFEnemySpawn).defeated, 1)


func test_dodge_avoids_damage() -> void:
	await _open()
	var hero: BFCharacter = _bot.character()
	var before: int = hero.health
	await _bot.tap(&"guard")
	assert_gt(hero.dodge_wait, 0.0)
	hero.take_hit(BFHit.make(null, 2))
	assert_eq(hero.health, before)


func test_guard() -> void:
	(BF.api.content.get_item(&"characters", &"t_hero") as BFCharacterDef).can_block = true
	var enemy: BFCharacter = await _dummy(Vector3(0, 0, -1.6))
	var hero: BFCharacter = _bot.character()
	var before: int = hero.health
	_bot.hold(&"guard", true)
	await _bot.frames(5)
	assert_true(hero.is_blocking)
	hero.take_hit(BFHit.make(enemy, 2))
	assert_eq(hero.health, before, "The guard stops a normal blow.")
	var heavy: BFHit = BFHit.make(enemy, 2)
	heavy.is_heavy = true
	hero.take_hit(heavy)
	assert_gt(hero.stun_time, 0.5, "A heavy blow breaks the guard.")


func test_plunge_hits_around() -> void:
	var enemy: BFCharacter = await _dummy(Vector3(0, 0, -1.2))
	var before: int = enemy.health
	_bot.hold(&"jump", true)
	await _bot.frames(18)
	await _bot.tap(&"attack")
	_bot.hold(&"jump", false)
	assert_true(await _bot.wait_for(func() -> bool: return enemy.health < before, 2.0))


func test_carry_and_throw() -> void:
	(BF.api.content.get_item(&"characters", &"t_hero") as BFCharacterDef).tags = [&"super_strength"]
	var enemy: BFCharacter = await _dummy(Vector3(0, 0, -1.2))
	var before: int = enemy.health
	await _bot.tap(&"special")
	assert_eq(enemy.mode, BFCharacter.Mode.CARRIED)
	assert_eq(_bot.character().carried, enemy)
	await _bot.frames(15)
	await _bot.tap(&"attack")
	assert_true(await _bot.wait_for(func() -> bool: return enemy.mode == BFCharacter.Mode.NORMAL, 3.0))
	assert_null(_bot.character().carried)
	assert_lt(enemy.health, before, "Being thrown hurts.")


func test_damage_types() -> void:
	var enemy: BFCharacter = await _dummy(Vector3(0, 0, -4))
	enemy.take_hit(BFHit.make(null, 1, [&"ice"] as Array[StringName]))
	assert_gt(enemy.stun_time, 0.5, "Ice freezes.")
	enemy.clear_effects()
	enemy.stun_time = 0.0
	await _bot.frames(20)
	var before: int = enemy.health
	enemy.take_hit(BFHit.make(null, 1, [&"heat"] as Array[StringName]))
	assert_true(await _bot.wait_for(func() -> bool: return enemy.health <= before - 2, 4.0), "Fire burns on.")


func test_weakness_doubles_damage() -> void:
	var enemy: BFCharacter = await _dummy(Vector3(0, 0, -4))
	enemy.def.weaknesses = [&"water"]
	var before: int = enemy.health
	enemy.take_hit(BFHit.make(null, 2, [&"water"] as Array[StringName]))
	assert_eq(before - enemy.health, 4)


func test_lives_mode_restarts_the_level() -> void:
	BF.api.config.death_mode = "lives"
	BF.api.config.lives = 2
	await _open()
	var policy: BFDeathPolicy = BF.service(&"death_policy")
	assert_eq(policy.get_lives(), 2)
	_bot.character().defeat()
	assert_eq(policy.get_lives(), 1)
	assert_true(await _bot.wait_for(func() -> bool: return _bot.character().is_alive(), 6.0))
	BF.api.events.subscribe(&"out_of_lives", _cancel)
	_bot.character().defeat()
	BF.api.events.unsubscribe(&"out_of_lives", _cancel)
	assert_eq(policy.get_lives(), 0)
	assert_true(_events.has(&"out_of_lives"))
	BF.api.config.lives = 3


func _cancel(event: BFEvent) -> void:
	_events.append(event.id)
	event.cancel()


func test_studs_are_dropped_on_death() -> void:
	await _open()
	BFSession.current.studs = 5000
	_bot.character().defeat()
	assert_lt(BFSession.current.studs, 5000, "Studs are lost.")
	assert_gt(BFSession.current.studs, 0)
	assert_eq(BFSession.current.deaths, 1)
	assert_true(await _bot.wait_for(func() -> bool: return _bot.character().is_alive(), 6.0), "The hero returns.")


func test_all_enemy_presets_fight() -> void:
	var presets: Array[StringName] = [&"core.melee", &"core.ranged", &"core.flying", &"core.swarm", &"core.turret", &"core.shielded"]
	for preset: StringName in presets:
		var id: StringName = StringName("t_" + String(preset).get_extension())
		_enemy(id, preset)
		_place(id, Vector3(0, 0, -5))
		await _open()
		var hero: BFCharacter = _bot.character()
		var before: int = hero.health
		assert_true(await _bot.wait_for(func() -> bool: return hero.health < before, 14.0), "%s hurts the hero" % preset)
		_level.free()
		await _bot.frames(2)
		_data = BFTestLevel.data()


func test_mini_boss_and_spawner() -> void:
	_enemy(&"t_small", &"core.swarm", 1)
	var caller: BFEnemyDef = _enemy(&"t_caller", &"core.spawner")
	caller.minion = &"t_small"
	caller.minion_seconds = 1.0
	_place(&"t_caller", Vector3(0, 0, -7))
	var strong: BFEnemyDef = _enemy(&"t_strong", &"core.mini_boss", 20)
	strong.attacks = [BFSlamAttack.new(), BFJumpAttack.new(), BFVolleyAttack.new()]
	strong.shows_bar = true
	_place(&"t_strong", Vector3(5, 0, -5))
	await _open()
	assert_true(await _bot.wait_for(func() -> bool: return BFEnemySystem.get_default().brains.size() >= 3, 8.0), "The spawner calls helpers.")
	assert_true(bool(BFBinding.read("boss.active")), "A mini boss shows its health.")
	_bot.character().is_invincible = true
	assert_true(await _bot.wait_for(func() -> bool: return not is_instance_valid(_brain(&"t_strong")) or _brain(&"t_strong").character.mode == BFCharacter.Mode.LOCKED, 14.0), "It jumps.")
	assert_true(await _bot.wait_for(func() -> bool: return _brain(&"t_strong").character.mode == BFCharacter.Mode.NORMAL, 4.0), "It lands.")


func test_enemies_stay_on_the_platform() -> void:
	_data.objects[0].properties[&"size"] = Vector3(6, 0.48, 6)
	_data.add(&"core.block", "far", Vector3(0, -0.48, -14), {&"size": Vector3(6, 0.48, 6)})
	_enemy(&"t_walker", &"core.melee").sight = 30.0
	_place(&"t_walker", Vector3(0, 0, -14))
	await _open()
	await _bot.frames(300)
	assert_gt(_brain(&"t_walker").character.global_position.y, -0.5, "It does not walk off the edge.")


func test_waves_and_objective() -> void:
	_enemy(&"t_wave", &"core.melee", 1)
	_place(&"t_wave", Vector3(0, 0, -6), {&"count": 2, &"waves": 2, &"wave_pause": 0.2})
	await _open()
	var done: Array[StringName] = []
	var place: BFEnemySpawn = _level.find_object(&"t_wave") as BFEnemySpawn
	place.triggered.connect(func(event: StringName, _values: Dictionary) -> void: done.append(event))
	place.run_action(&"defeat_all")
	assert_does_not_have(done, &"all_defeated")
	assert_true(await _bot.wait_for(func() -> bool: return place.living.size() == 2, 3.0), "The second wave comes.")
	place.run_action(&"defeat_all")
	assert_has(done, &"all_defeated")
	assert_eq(place.defeated, 4)


func test_enemy_vehicle() -> void:
	var tank: BFVehicleDef = BFVehicleDef.new()
	tank.id = &"t_tank"
	BF.api.content.add(&"vehicles", tank)
	_enemy(&"t_pilot", &"core.melee")
	_data.add(&"core.enemy_vehicle", "tank", Vector3(0, 0.3, -14), {&"vehicle": &"t_tank", &"enemy": &"t_pilot"})
	await _open()
	var vehicle: BFEnemyVehicle = _level.find_object(&"tank") as BFEnemyVehicle
	assert_eq(vehicle.driver, vehicle.pilot)
	var from: Vector3 = vehicle.body.global_position
	await _bot.frames(90)
	assert_gt(vehicle.body.global_position.distance_to(from), 1.0, "It drives.")
	vehicle.wreck()
	await _bot.frames(3)
	assert_null(_level.find_object(&"tank"))
	BF.api.content.remove(&"vehicles", &"t_tank")
