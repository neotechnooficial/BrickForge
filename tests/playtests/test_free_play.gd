extends GutTest
## M3 acceptance: a minikit behind a grapple point is out of reach in Story Mode and can be collected in Free Play.

const CAST: Array[StringName] = [&"t_a", &"t_b"]

var _bot: BFBot
var _level: BFLevel


func before_each() -> void:
	BF.api = (BFKernel as BFKernelService).api
	BF.api.save.new_game(0)
	BF.api.players.join(BFPlayer.KEYBOARD)
	_bot = BFBot.new(get_tree())
	BFTestLevel.character(&"t_a")
	BFTestLevel.character(&"t_b")
	var climber: BFCharacterDef = BFTestLevel.character(&"t_climber", [&"t_hook"])
	climber.unlock.kind = BFUnlockRule.Kind.BUY


func after_each() -> void:
	if is_instance_valid(_level):
		_level.free()
	BFTestLevel.forget([&"t_a", &"t_b", &"t_climber"] as Array[StringName])
	await _bot.stop()
	BF.api.save.current_slot = -1


func _open(free_play: bool) -> void:
	var data: BFLevelData = BFTestLevel.data()
	data.add(&"core.block", "tower", Vector3(0, 0, -6), {&"size": Vector3(4, 4.8, 4)})
	data.add(&"core.grapple_point", "hook", Vector3(0, 6.5, -4), {&"landing": Vector3(0, -1.5, -1.0), &"required": BFTagRequirement.all([&"t_hook"])})
	data.add(&"core.collectible", "kit", Vector3(0, 4.8, -7))
	_level = BFTestLevel.open(get_tree(), data, CAST, free_play)
	await _bot.frames(20)


func test_story_cannot_reach_it() -> void:
	await _open(false)
	await _bot.walk_to(Vector3(0, 0, -2.5))
	await _bot.tap(&"special")
	await _bot.tap(&"swap")
	await _bot.tap(&"special")
	await _bot.frames(60)
	assert_eq(_level.session.get_count(&"core.minikit"), 0)
	assert_lt(_bot.character().global_position.y, 1.0)
	assert_eq(_level.party.size(), 2)


func test_free_play_brings_the_climber() -> void:
	(BF.service(&"progress") as BFProgress).unlock_character(&"t_climber")
	await _open(true)
	var ids: Array[StringName] = []
	for member: BFCharacter in _level.party:
		ids.append(member.def.id)
	assert_has(ids, &"t_climber", "the party covers all unlocked tags")
	await _bot.walk_to(Vector3(0, 0, -2.5))
	# The character in front has no hook. Special explains it, swap brings the right one.
	await _bot.tap(&"special")
	await _bot.tap(&"swap")
	assert_true(_bot.character().has_tag(&"t_hook"))
	await _bot.walk_to(Vector3(0, 0, -2.5))
	await _bot.tap(&"special")
	await _bot.wait_for(func() -> bool: return _bot.character().is_on_floor() and _bot.character().global_position.y > 4.0, 4.0)
	await _bot.walk_to(Vector3(0, 4.8, -7))
	assert_eq(_level.session.get_count(&"core.minikit"), 1)


func test_wheel_replaces_the_character() -> void:
	(BF.service(&"progress") as BFProgress).unlock_character(&"t_climber")
	await _open(true)
	var player: BFPlayer = BF.api.players.get_player(0)
	assert_true(_level.swap_in(player, &"inventor"))
	assert_eq(_bot.character().def.id, &"inventor")
	_bot.hold(&"character_wheel", true)
	await _bot.frames(3)
	assert_true(player.is_in_menu)
	_bot.hold(&"character_wheel", false)
	await _bot.frames(3)
	assert_true(player.is_in_menu, "a short press keeps it open")
	await _bot.tap(&"special")
	await _bot.frames(3)
	assert_false(player.is_in_menu)
