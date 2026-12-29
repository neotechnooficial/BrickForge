extends GutTest
## Behaviors of partners, and going down instead of being defeated.

class StubbornPartner extends BFPartnerBehavior:
	func think(_leader: BFCharacter, _delta: float) -> void:
		if character.global_position.x < 6.0:
			character.intent.move = Vector3.RIGHT


	func will_revive(_friend: BFCharacter) -> bool:
		return false


class InstantPolicy extends BFDeathPolicy:
	func get_revive_speed(_character: BFCharacter, _helpers: Array[BFCharacter]) -> float:
		return 100.0


	func get_downed_seconds(_character: BFCharacter) -> float:
		return 7.0


var _policy: BFDeathPolicy
var _bot: BFBot
var _level: BFLevel
var _data: BFLevelData
var _seen: Array[StringName] = []
var _listeners: Dictionary[StringName, Callable] = {}


func before_each() -> void:
	BF.api = (BFKernel as BFKernelService).api
	BF.api.save.new_game(0)
	BF.api.players.join(BFPlayer.KEYBOARD)
	BF.api.config.death_mode = "downed"
	_bot = BFBot.new(get_tree())
	_data = BFTestLevel.data()
	_seen.clear()
	for event: StringName in [&"character_downed", &"character_revived", &"character_defeated"] as Array[StringName]:
		_listeners[event] = func(_event: BFEvent) -> void: _seen.append(event)
		BF.api.events.subscribe(event, _listeners[event])
	BFTestLevel.character(&"t_one")
	BFTestLevel.character(&"t_two")


func after_each() -> void:
	for event: StringName in _listeners:
		BF.api.events.unsubscribe(event, _listeners[event])
	await _bot.stop()
	if is_instance_valid(_level):
		_level.free()
	BF.api.config.death_mode = "classic"
	BF.api.config.downed_seconds = 20.0
	BF.api.config.revive_seconds = 2.0
	BF.api.config.helpers_add_up = true
	BF.api.config.revive_drain = 0.5
	if _policy != null:
		BF.api.services.replace(&"death_policy", _policy)
		_policy = null
	BF.api.config.partner_behavior = &"core.helper"
	BFTestLevel.forget([&"t_one", &"t_two", &"t_three"] as Array[StringName])
	BF.api.content.remove(&"enemies", &"t_dummy")
	BF.api.save.current_slot = -1


func _open() -> BFCharacter:
	_level = BFTestLevel.open(get_tree(), _data, [&"t_one", &"t_two"])
	await _bot.frames(20)
	return _bot.character()


func _partner() -> BFCharacter:
	return _level.party[1] if _level.party[0] == _bot.character() else _level.party[0]


func _stubborn() -> void:
	if not BF.api.registry.has_entry(&"partner_behaviors", &"t.stubborn"):
		BF.api.registry.register(&"partner_behaviors", &"t.stubborn", StubbornPartner)
	BF.api.config.partner_behavior = &"t.stubborn"


func _knock_out(who: BFCharacter) -> void:
	who.invulnerable_time = 0.0
	who.take_hit(BFHit.make(null, 99))


func test_partner_helps_the_player_up() -> void:
	var hero: BFCharacter = await _open()
	_level.session.add_studs(1000, 0)
	_knock_out(hero)
	assert_true(hero.is_down())
	assert_false(hero.is_alive())
	assert_false(hero.can_act())
	assert_eq(_level.get_nearest_character(hero.global_position), _partner(), "enemies look for somebody else")
	assert_true(await _bot.wait_for(func() -> bool: return hero.is_alive(), 8.0))
	assert_eq(hero.health, 4, "half of the health")
	assert_eq(_seen, [&"character_downed", &"character_revived"] as Array[StringName], "being down is no defeat")
	assert_eq([_level.session.deaths, _level.session.studs], [0, 1000])
	await _bot.frames(3)
	assert_false(is_instance_valid(hero.revive_point))


func test_nobody_helps_in_time() -> void:
	BF.api.config.downed_seconds = 3.0
	_stubborn()
	var hero: BFCharacter = await _open()
	_level.session.add_studs(1000, 0)
	_knock_out(hero)
	await _bot.frames(60)
	assert_true(hero.is_down())
	await _bot.tap(&"swap")
	assert_ne(_bot.character(), hero, "the player may change to the friend")
	assert_true(await _bot.wait_for(func() -> bool: return hero.mode == BFCharacter.Mode.DEAD, 3.0))
	assert_eq(_level.session.deaths, 1, "changing the character does not avoid the defeat")
	assert_eq(_level.session.studs, 900)
	assert_true(await _bot.wait_for(func() -> bool: return hero.is_alive(), 3.0))
	assert_eq(hero.health, hero.get_max_health())
	assert_null(hero.downed_player)


func test_player_helps_the_partner_up() -> void:
	_data.add(&"core.lever", "lever", Vector3(1.0, 0, 0))
	var hero: BFCharacter = await _open()
	var friend: BFCharacter = _partner()
	hero.global_position = Vector3(0, 0.1, 0.5)
	friend.global_position = Vector3(1.0, 0.1, 0.5)
	_knock_out(friend)
	await _bot.frames(5)
	var full: float = friend.downed_time
	_bot.hold(&"special", true)
	await _bot.frames(60)
	assert_eq(hero.busy_with, friend.revive_point as BFInteractable, "a friend comes before the lever")
	assert_almost_eq(friend.downed_time, full, 0.1, "the time stands still")
	assert_between(friend.revive_point.progress, 0.3, 0.7)
	assert_true(await _bot.wait_for(func() -> bool: return friend.is_alive(), 3.0))
	_bot.hold(&"special", false)


func test_everybody_down_is_a_defeat() -> void:
	_stubborn()
	var hero: BFCharacter = await _open()
	var friend: BFCharacter = _partner()
	_knock_out(friend)
	assert_true(friend.is_down())
	_knock_out(hero)
	assert_eq(hero.mode, BFCharacter.Mode.DEAD, "nobody is left who could help")
	await _bot.frames(3)
	assert_eq(friend.mode, BFCharacter.Mode.DEAD)
	assert_eq(_level.session.deaths, 1, "mistakes of partners are free")
	assert_true(await _bot.wait_for(func() -> bool: return hero.is_alive() and friend.is_alive(), 4.0))


func test_falls_and_other_rules_defeat_at_once() -> void:
	_stubborn()
	var hero: BFCharacter = await _open()
	_knock_out(hero)
	hero.global_position.y = _level.data.kill_height - 5.0
	await _bot.frames(3)
	assert_eq(hero.mode, BFCharacter.Mode.DEAD, "nobody waits at the bottom of a pit")
	assert_true(await _bot.wait_for(func() -> bool: return hero.is_alive(), 4.0))
	BF.api.config.death_mode = "classic"
	_knock_out(hero)
	assert_eq(hero.mode, BFCharacter.Mode.DEAD, "classic rules stay as they are")
	assert_eq(_level.session.deaths, 2)


func test_event_can_forbid_it() -> void:
	var forbid: Callable = func(event: BFEvent) -> void: event.cancel()
	BF.api.events.subscribe(&"character_downed", forbid)
	var hero: BFCharacter = await _open()
	_knock_out(hero)
	BF.api.events.unsubscribe(&"character_downed", forbid)
	assert_eq(hero.mode, BFCharacter.Mode.DEAD)


func test_behaviors_come_from_the_character_or_the_game() -> void:
	BFTestLevel.character(&"t_two").partner_behavior = &"core.peaceful"
	var enemy: BFEnemyDef = BFEnemyDef.new()
	enemy.id = &"t_dummy"
	enemy.figure.id = &"t_dummy"
	BF.api.content.add(&"enemies", enemy)
	_data.add(&"core.enemy", "foe", Vector3(0, 0, -9), {&"enemy": &"t_dummy"})
	var hero: BFCharacter = await _open()
	hero.is_invincible = true
	var friend: BFCharacter = _partner()
	friend.is_invincible = true
	var brain: BFEnemyBrain = (_level.find_object(&"foe") as BFEnemySpawn).living[0]
	brain.is_active = false
	brain.character.intent.clear()
	brain.character.global_position = Vector3(0, 0, -9)
	brain.character.velocity = Vector3.ZERO
	var partners: BFPartnerBrain = _level.get_partner_brain()
	assert_true(partners.get_behavior(friend) is BFPeacefulPartner)
	await _bot.frames(90)
	assert_lt(friend.global_position.distance_to(hero.global_position), 3.5, "the peaceful one stays")
	friend.def.partner_behavior = &"core.fierce"
	assert_true(partners.get_behavior(friend) is BFFiercePartner)
	assert_true(await _bot.wait_for(func() -> bool: return friend.global_position.distance_to(brain.character.global_position) < 2.0, 4.0))
	friend.def.partner_behavior = &""
	_stubborn()
	assert_true(partners.get_behavior(friend) is StubbornPartner, "empty follows the game settings")
	BF.api.config.partner_behavior = &"module.that.is.off"
	assert_eq(partners.get_behavior(friend).get_script(), BFPartnerBehavior, "unknown names fall back to the helper")


func test_two_players_in_a_boss_battle() -> void:
	var def: BFBossDefinition = BFBossDefinition.new()
	def.id = &"t_boss"
	var phase: BFBossPhase = BFBossPhase.new()
	phase.attacks = [BFGrabAttack.new(), BFChargeAttack.new()] as Array[BFEnemyAttack]
	def.phases = [phase] as Array[BFBossPhase]
	BF.api.content.add(&"bosses", def)
	_data.add(&"core.boss", "boss", Vector3(0, 0, -7), {&"boss": &"t_boss"})
	var first: BFCharacter = await _open()
	var player: BFPlayer = BF.api.players.join(40)
	await _bot.frames(5)
	var second: BFCharacter = player.active_character as BFCharacter
	assert_ne(second, first)
	first.is_invincible = true
	var boss: BFBoss = _level.find_object(&"boss") as BFBoss
	boss.start()
	assert_true(await _bot.wait_for(func() -> bool: return boss.state == BFBoss.State.FIGHT, 6.0))
	# Down while the boss holds it: the character must not stay stuck in the air.
	second.mode = BFCharacter.Mode.CARRIED
	_knock_out(second)
	await _bot.frames(30)
	assert_true(second.is_down())
	assert_eq(boss.brain.target, first, "the boss turns to the one who stands")
	first.global_position = second.global_position + Vector3(0.6, 0.1, 0)
	_bot.hold(&"special", true)
	assert_true(await _bot.wait_for(func() -> bool: return second.is_alive(), 5.0))
	_bot.hold(&"special", false)
	assert_eq(second.mode, BFCharacter.Mode.NORMAL)
	assert_eq(second.get_player(), player)
	BF.api.content.remove(&"bosses", &"t_boss")


func _revive_frames(point: BFRevivePoint, helpers: Array[BFCharacter], frames: int) -> float:
	var before: float = point.progress
	point.users = helpers
	for index: int in frames:
		point._physics_process(1.0 / 60.0)
	point.users = [] as Array[BFCharacter]
	return point.progress - before


func test_standard_pace_is_the_same_as_before() -> void:
	_stubborn()
	var hero: BFCharacter = await _open()
	var friend: BFCharacter = _partner()
	_knock_out(friend)
	var point: BFRevivePoint = friend.revive_point
	assert_eq(friend.downed_time, 20.0)
	assert_almost_eq(_revive_frames(point, [hero] as Array[BFCharacter], 30), 0.25, 0.001, "2 seconds for one friend")
	assert_almost_eq(_revive_frames(point, [hero, hero] as Array[BFCharacter], 30), 0.5, 0.001, "two are twice as fast")
	assert_almost_eq(_revive_frames(point, [] as Array[BFCharacter], 60), -0.25, 0.001)


func test_slow_revive_without_limit() -> void:
	BF.api.config.downed_seconds = 0.0
	BF.api.config.revive_seconds = 5.0
	BF.api.config.helpers_add_up = false
	BF.api.config.revive_drain = 2.0
	_stubborn()
	var hero: BFCharacter = await _open()
	var friend: BFCharacter = _partner()
	_knock_out(friend)
	var point: BFRevivePoint = friend.revive_point
	assert_false(friend.has_downed_limit())
	assert_almost_eq(_revive_frames(point, [hero] as Array[BFCharacter], 60), 0.2, 0.001)
	assert_almost_eq(_revive_frames(point, [hero, hero] as Array[BFCharacter], 60), 0.2, 0.001, "helpers do not add up")
	assert_almost_eq(_revive_frames(point, [] as Array[BFCharacter], 30), -0.2, 0.001, "twice as fast as it fills")
	point.progress = 0.0
	hero.global_position = Vector3(0, 0.1, 10)
	friend.global_position = Vector3(10, 0.1, 10)
	await _bot.frames(60 * 25)
	assert_true(friend.is_down(), "nobody runs out of time")
	assert_eq(point._label.text, "", "no countdown")
	hero.global_position = friend.global_position + Vector3(-0.8, 0.1, 0)
	await _bot.frames(5)
	_bot.hold(&"special", true)
	await _bot.frames(280)
	assert_true(friend.is_down(), "five seconds are not over")
	await _bot.frames(30)
	_bot.hold(&"special", false)
	assert_true(friend.is_alive())
	assert_eq(friend.health, 4, "half of the health")


func test_giving_up_without_a_limit() -> void:
	BF.api.config.downed_seconds = 0.0
	_stubborn()
	var hero: BFCharacter = await _open()
	_bot.hold(&"special", true)
	await _bot.frames(5)
	_knock_out(hero)
	await _bot.frames(240)
	assert_true(hero.is_down(), "a button that was held before does not count")
	_bot.hold(&"special", false)
	await _bot.frames(3)
	await _bot.tap(&"special", 100)
	assert_true(hero.is_down(), "letting go stops it")
	assert_eq(hero.give_up_share, 0.0)
	await _bot.tap(&"special", 190)
	assert_eq(hero.mode, BFCharacter.Mode.DEAD)
	assert_eq(_level.session.deaths, 1)


func test_holding_special_does_nothing_with_a_limit() -> void:
	_stubborn()
	var hero: BFCharacter = await _open()
	_knock_out(hero)
	await _bot.frames(3)
	await _bot.tap(&"special", 240)
	assert_true(hero.is_down())


func test_unreachable_friend_can_be_chosen_to_give_up() -> void:
	_stubborn()
	var hero: BFCharacter = await _open()
	var friend: BFCharacter = _partner()
	_knock_out(friend)
	await _bot.tap(&"swap")
	assert_eq(_bot.character(), hero, "with a limit fallen friends are skipped")
	friend.revive()
	friend.invulnerable_time = 0.0
	BF.api.config.downed_seconds = 0.0
	_knock_out(friend)
	await _bot.tap(&"swap")
	assert_eq(_bot.character(), friend)
	await _bot.frames(3)
	await _bot.tap(&"special", 190)
	assert_eq(friend.mode, BFCharacter.Mode.DEAD)


func test_modules_can_replace_the_steps() -> void:
	_stubborn()
	var hero: BFCharacter = await _open()
	_policy = BF.service(&"death_policy")
	BF.api.services.replace(&"death_policy", InstantPolicy.new())
	var friend: BFCharacter = _partner()
	_knock_out(friend)
	assert_eq(friend.downed_time, 7.0)
	_revive_frames(friend.revive_point, [hero] as Array[BFCharacter], 1)
	assert_true(friend.is_alive())


func test_other_partners_fight_while_the_player_is_down() -> void:
	BF.api.config.downed_seconds = 0.0
	BF.api.config.revive_seconds = 10.0
	BFTestLevel.character(&"t_three")
	var enemy: BFEnemyDef = BFEnemyDef.new()
	enemy.id = &"t_dummy"
	enemy.figure.id = &"t_dummy"
	enemy.figure.max_hearts = 20
	BF.api.content.add(&"enemies", enemy)
	_data.add(&"core.enemy", "foe", Vector3(0, 0, -5), {&"enemy": &"t_dummy"})
	_level = BFTestLevel.open(get_tree(), _data, [&"t_one", &"t_two", &"t_three"])
	await _bot.frames(5)
	var brain: BFEnemyBrain = (_level.find_object(&"foe") as BFEnemySpawn).living[0]
	brain.is_active = false
	brain.character.intent.clear()
	var hero: BFCharacter = _bot.character()
	for member: BFCharacter in _level.party:
		member.is_invincible = member != hero
	_level.party[1].global_position = hero.global_position + Vector3(0.8, 0.1, 0)
	_knock_out(hero)
	var before: int = brain.character.health
	assert_true(await _bot.wait_for(func() -> bool: return brain.character.health < before, 6.0), "the free partner fights")
	assert_true(hero.is_down())
	assert_gt(hero.revive_point.progress, 0.0, "while the other one helps")
