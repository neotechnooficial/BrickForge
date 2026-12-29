extends GutTest
## Two players fight each other until one has enough points.

var _bot: BFBot
var _level: BFLevel


func before_each() -> void:
	BF.api = (BFKernel as BFKernelService).api
	BF.api.save.new_game(0)
	BF.api.save.current_slot = -1
	BF.api.players.join(BFPlayer.KEYBOARD)
	_bot = BFBot.new(get_tree())
	BFTestLevel.character(&"t_a")
	BFTestLevel.character(&"t_b")


func after_each() -> void:
	BFMenus.get_default().close_all()
	if is_instance_valid(_level):
		_level.free()
	BFTestLevel.forget([&"t_a", &"t_b"] as Array[StringName])
	await _bot.stop()


func test_battle_ends_with_a_winner() -> void:
	var data: BFLevelData = BFTestLevel.data()
	data.add(&"core.arena", "arena", Vector3.ZERO, {&"needed": 2})
	_level = BFTestLevel.open(get_tree(), data, [&"t_a", &"t_b"] as Array[StringName])
	await _bot.frames(10)
	assert_false(BFArena.current.is_running, "waits for the second player")
	BF.api.players.join(0)
	await _bot.frames(5)
	assert_true(BFArena.current.is_running)
	var first: BFCharacter = BF.api.players.get_player(0).active_character as BFCharacter
	var second: BFCharacter = BF.api.players.get_player(1).active_character as BFCharacter
	assert_ne(first.team, second.team)
	assert_true(second.hurtbox.can_be_hurt_by(first), "players can hurt each other")
	var winners: Array[int] = []
	var listener: Callable = func(event: BFEvent) -> void: winners.append(event.data[&"winner"])
	BF.api.events.subscribe(&"arena_finished", listener)
	for index: int in 2:
		BF.api.events.emit(&"character_defeated", {&"character": second, &"hit": null})
	BF.api.events.unsubscribe(&"arena_finished", listener)
	assert_eq(winners, [0] as Array[int])
	assert_true(BF.api.hud.read_source(&"arena", 0)["score_1"] == 2)
