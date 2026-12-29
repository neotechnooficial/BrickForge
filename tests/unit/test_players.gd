extends GutTest

var _players: BFPlayersService


func before_each() -> void:
	_players = add_child_autofree(BFPlayersService.new())
	_players.setup(autofree(BFEventBus.new()) as BFEventBus)


func after_each() -> void:
	for player: BFPlayer in _players.get_players():
		_players.leave(player)


func _characters(count: int) -> Array[Node]:
	var result: Array[Node] = []
	for index: int in count:
		result.append(autofree(Node.new()))
	return result


func _start_press(device: int) -> InputEventJoypadButton:
	var event: InputEventJoypadButton = InputEventJoypadButton.new()
	event.device = device
	event.button_index = JOY_BUTTON_START
	event.pressed = true
	return event


func test_join_leave_and_slot_reuse() -> void:
	var first: BFPlayer = _players.join(BFPlayer.KEYBOARD)
	var second: BFPlayer = _players.join(0)
	assert_eq(second.index, 1)
	assert_null(_players.join(1), "full")
	_players.leave(first)
	assert_false(InputMap.has_action(&"bf_p0_jump"))
	assert_eq(second.index, 1, "the other player keeps the slot")
	assert_eq(_players.join(1).index, 0)


func test_input_is_separate_per_device() -> void:
	_players.join(0)
	_players.join(1)
	var press: InputEventJoypadButton = InputEventJoypadButton.new()
	press.device = 1
	press.button_index = JOY_BUTTON_A
	press.pressed = true
	assert_false(press.is_action(&"bf_p0_jump"))
	assert_true(press.is_action(&"bf_p1_jump"))


func test_drop_in() -> void:
	_players.join(BFPlayer.KEYBOARD)
	_players._input(_start_press(0))
	assert_eq(_players.get_players().size(), 1, "off by default")
	_players.allow_drop_in = true
	_players._input(_start_press(0))
	assert_eq(_players.get_players().size(), 2)


func test_single_player_can_switch_device() -> void:
	_players.allow_drop_in = true
	var player: BFPlayer = _players.join(BFPlayer.KEYBOARD)
	var press: InputEventJoypadButton = _start_press(0)
	press.button_index = JOY_BUTTON_A
	_players._input(press)
	assert_eq(player.device, 0)


func test_swapping_in_a_shared_party() -> void:
	var party: Array[Node] = _characters(3)
	var one: BFPlayer = _players.join(BFPlayer.KEYBOARD)
	var two: BFPlayer = _players.join(0)
	_players.set_party(one, party)
	_players.set_party(two, party)
	assert_same(one.active_character, party[0])
	assert_same(two.active_character, party[1])
	assert_eq(_players.cycle_character(one), OK)
	assert_same(one.active_character, party[2], "skips the character of player two")
	assert_eq(_players.swap_to(one, party[1]), ERR_ALREADY_IN_USE)
	assert_eq(_players.cycle_character(one, -1), OK)
	assert_same(one.active_character, party[0])


func test_party_of_one_cannot_cycle() -> void:
	var player: BFPlayer = _players.join(BFPlayer.KEYBOARD)
	_players.set_party(player, _characters(1))
	assert_eq(_players.cycle_character(player), ERR_UNAVAILABLE)
