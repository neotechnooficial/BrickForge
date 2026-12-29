extends GutTest
## Boss battles with two players, and split-screen.

class CodeBoss:
	extends BFBossBehavior
	static var phases_seen: Array[int] = []

	func phase_started(index: int, _phase: BFBossPhase) -> void:
		phases_seen.append(index)

	func accepts_hit(hit: BFHit) -> bool:
		return &"magic" in hit.tags

var _bot: BFBot
var _level: BFLevel
var _data: BFLevelData
var _second: BFPlayer
var _boss_events: Array[StringName] = []


func before_each() -> void:
	BF.api = (BFKernel as BFKernelService).api
	BF.api.save.new_game(0)
	BF.api.players.join(BFPlayer.KEYBOARD)
	_bot = BFBot.new(get_tree())
	_data = BFTestLevel.data()
	_boss_events.clear()
	BFTestLevel.character(&"t_one")
	BFTestLevel.character(&"t_two")


func after_each() -> void:
	BF.api.config.split_screen = "dynamic"
	if is_instance_valid(_level):
		_level.free()
	BFTestLevel.forget([&"t_one", &"t_two"] as Array[StringName])
	BF.api.content.remove(&"bosses", &"t_boss")
	BF.api.content.remove(&"enemies", &"t_helper")
	await _bot.stop()
	BF.api.save.current_slot = -1


func _boss_def() -> BFBossDefinition:
	var def: BFBossDefinition = BFBossDefinition.new()
	def.id = &"t_boss"
	def.display_name = "Test Boss"
	def.health = 30
	def.figure.height = 2.6
	def.figure.radius = 0.7
	for index: int in 3:
		var phase: BFBossPhase = BFBossPhase.new()
		phase.at_health = [1.0, 0.66, 0.33][index]
		phase.attacks = [[BFChargeAttack.new(), BFSlamAttack.new()] as Array[BFEnemyAttack], [BFVolleyAttack.new(), BFJumpAttack.new()] as Array[BFEnemyAttack], [BFHazardAttack.new(), BFBeamSweepAttack.new()] as Array[BFEnemyAttack]][index]
		def.phases.append(phase)
	BF.api.content.add(&"bosses", def)
	return def


func _open(with_second: bool = true) -> void:
	_level = BFTestLevel.open(get_tree(), _data, [&"t_one", &"t_two"])
	await _bot.frames(10)
	if with_second:
		_second = BF.api.players.join(40)
		await _bot.frames(5)


func _boss() -> BFBoss:
	return _level.find_object(&"boss") as BFBoss


func _open_with_boss() -> BFBoss:
	_data.add(&"core.boss", "boss", Vector3(0, 0, -7), {&"boss": &"t_boss", &"appears": "logic"})
	await _open()
	_boss().triggered.connect(func(event: StringName, _values: Dictionary) -> void: _boss_events.append(event))
	_boss().start()
	assert_true(await _bot.wait_for(func() -> bool: return _boss().state == BFBoss.State.FIGHT, 6.0), "The battle begins.")
	return _boss()


func test_two_players_beat_three_phases() -> void:
	var def: BFBossDefinition = _boss_def()
	def.phases[1].helper = &"t_helper"
	def.phases[1].helper_count = 2
	var helper: BFEnemyDef = BFEnemyDef.new()
	helper.id = &"t_helper"
	BF.api.content.add(&"enemies", helper)
	var boss: BFBoss = await _open_with_boss()
	assert_not_null(_second.active_character, "Player two has a character.")
	assert_ne(_second.active_character, _bot.character())
	assert_eq(str(BFBinding.read("boss.name")), "Test Boss")
	var players: Array[BFCharacter] = [_bot.character(), _second.active_character as BFCharacter]
	var start_health: int = players[0].health + players[1].health
	assert_true(await _bot.wait_for(func() -> bool: return players[0].health + players[1].health < start_health, 20.0), "The boss hurts somebody.")
	for expected: int in [1, 2] as Array[int]:
		boss.character.invulnerable_time = 0.0
		boss.character.take_hit(BFHit.make(players[expected % 2], 100))
		assert_gt(boss.character.health, 0, "One blow cannot skip a phase.")
		assert_true(await _bot.wait_for(func() -> bool: return boss.phase_index == expected and boss.state == BFBoss.State.FIGHT, 6.0), "Phase %d" % (expected + 1))
		assert_true(await _bot.wait_for(func() -> bool: return expected != 1 or boss.helpers.size() == 2, 4.0), "Helpers come.")
		await _bot.frames(200)
	boss.character.invulnerable_time = 0.0
	boss.character.take_hit(BFHit.make(players[0], 100))
	await _bot.frames(3)
	assert_eq(boss.state, BFBoss.State.DEFEATED)
	for event: StringName in [&"phase_1", &"phase_2", &"phase_3", &"defeated"] as Array[StringName]:
		assert_has(_boss_events, event)
	assert_false(bool(BFBinding.read("boss.active")))


func test_weak_points_cannon_and_rest() -> void:
	var def: BFBossDefinition = _boss_def()
	def.phases[0].vulnerable = BFBossPhase.Vulnerable.WEAK_POINTS
	def.phases[0].weak_points = PackedVector3Array([Vector3(0, 1.5, 0.8), Vector3(0, 1.5, -0.8)])
	def.phases[0].weak_point_hits = 1
	def.phases[1].vulnerable = BFBossPhase.Vulnerable.ONLY_TAGS
	_data.add(&"core.cannon", "cannon", Vector3(8, 0, 0))
	var boss: BFBoss = await _open_with_boss()
	await _bot.frames(2)
	var hero: BFCharacter = _bot.character()
	hero.is_invincible = true
	(_second.active_character as BFCharacter).is_invincible = true
	boss.character.take_hit(BFHit.make(hero, 5))
	assert_eq(boss.character.health, 30, "Only the weak points can be hurt.")
	assert_eq(boss._weak_points.size(), 2)
	for point: BFWeakPoint in boss._weak_points.duplicate():
		point.hurtbox.receive(BFHit.make(hero, 1))
	assert_eq(boss.character.health, 20)
	boss.hurt(5)
	assert_true(await _bot.wait_for(func() -> bool: return boss.phase_index == 1 and boss.state == BFBoss.State.FIGHT, 6.0))
	var before: int = boss.character.health
	boss.character.take_hit(BFHit.make(hero, 5))
	assert_eq(boss.character.health, before)
	assert_true(await _bot.use(&"cannon", func() -> bool: return boss.character.health < before, 14.0), "The cannon hurts the boss.")


func test_finisher() -> void:
	var def: BFBossDefinition = _boss_def()
	def.phases.resize(1)
	def.finisher = &"core.quick_time"
	var boss: BFBoss = await _open_with_boss()
	boss.character.take_hit(BFHit.make(_bot.character(), 100))
	assert_true(await _bot.wait_for(func() -> bool: return boss.state == BFBoss.State.BEATEN, 2.0))
	boss.start_finisher(_bot.character())
	assert_not_null(BFMiniGameHost.get_default().get_game(_bot.character()))
	BFMiniGameHost.get_default().get_game(_bot.character()).finish(true)
	await _bot.frames(3)
	assert_eq(boss.state, BFBoss.State.DEFEATED)


func test_boss_controlled_by_code() -> void:
	CodeBoss.phases_seen.clear()
	BF.api.registry.register(&"boss_behaviors", &"test.code", CodeBoss, true)
	var def: BFBossDefinition = _boss_def()
	def.behavior = &"test.code"
	var boss: BFBoss = await _open_with_boss()
	boss.character.take_hit(BFHit.make(_bot.character(), 3))
	assert_eq(boss.character.health, 30)
	boss.character.take_hit(BFHit.make(_bot.character(), 30, [&"magic"] as Array[StringName]))
	assert_true(await _bot.wait_for(func() -> bool: return boss.phase_index == 1, 3.0))
	assert_eq(CodeBoss.phases_seen, [0, 1] as Array[int])


func test_split_screen_splits_and_merges() -> void:
	_data.objects[0].properties[&"size"] = Vector3(80, 0.48, 80)
	await _open()
	var split: BFSplitScreen = BF.service(&"split_screen")
	assert_false(split.is_split(), "Together: one picture.")
	var other: BFCharacter = _second.active_character as BFCharacter
	other.global_position = _bot.character().global_position + Vector3(30, 0.1, 0)
	await _bot.frames(5)
	assert_eq(split.layout, "dynamic")
	assert_eq(BF.api.camera.views.size(), 2)
	other.global_position = _bot.character().global_position + Vector3(2, 0.1, 0)
	await _bot.frames(5)
	assert_false(split.is_split())
	assert_eq(BF.api.camera.views.size(), 0)
	BF.api.config.split_screen = "vertical"
	await _bot.frames(5)
	assert_eq(BF.api.camera.get_view_rect(1), Rect2(0.5, 0.0, 0.5, 1.0))
	BF.api.config.split_screen = "off"
	other.global_position = _bot.character().global_position + Vector3(30, 0.1, 0)
	await _bot.frames(200)
	assert_lt(other.global_position.distance_to(_bot.character().global_position), 21.0, "Nobody leaves the picture.")


func test_more_players_than_characters() -> void:
	BF.api.players.max_players = 3
	await _open()
	var third: BFPlayer = BF.api.players.join(41)
	await _bot.frames(5)
	assert_not_null(third.active_character)
	assert_eq(_level.party.size(), 3)
	BF.api.players.max_players = BF.api.config.max_players
