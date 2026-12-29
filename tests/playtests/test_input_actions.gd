extends GutTest
## Actions added by a game: mouse, triggers, rebinding, prompts and abilities.

const HOOK: StringName = &"t_hook"

var _bot: BFBot
var _level: BFLevel


func before_each() -> void:
	BF.api = (BFKernel as BFKernelService).api
	BF.api.save.new_game(0)
	BF.api.players.join(BFPlayer.KEYBOARD)
	_bot = BFBot.new(get_tree())
	assert_eq(BF.api.input.register_action(HOOK, BF.api.input.mouse(MOUSE_BUTTON_RIGHT), BFInputBindings.TRIGGER_RIGHT, "Hook"), OK)


func after_each() -> void:
	BFInputBindings.custom_keys.clear()
	BFInputBindings.custom_buttons.clear()
	await _bot.stop()
	if is_instance_valid(_level):
		_level.free()
	BF.api.input._actions.erase(HOOK)
	BFTestLevel.forget([&"t_one", &"t_two"] as Array[StringName])
	BF.api.save.current_slot = -1
	BFOptions.get_default().reset_controls()


func _click(button: MouseButton, pressed: bool) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = button
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func test_mouse_button_works_for_a_player_who_joined_before() -> void:
	var player: BFPlayer = BF.api.players.get_player(0)
	assert_false(player.is_pressed(HOOK))
	_click(MOUSE_BUTTON_RIGHT, true)
	assert_true(player.is_pressed(HOOK))
	_click(MOUSE_BUTTON_RIGHT, false)
	assert_false(player.is_pressed(HOOK))
	assert_eq(BFBinding.fill("{prompt.t_hook}"), "Right Mouse")


func test_gamepad_uses_the_trigger() -> void:
	BF.api.players.set_device(BF.api.players.get_player(0), 3)
	var events: Array[InputEvent] = InputMap.action_get_events(BFInputBindings.action_name(0, HOOK))
	assert_eq(events.size(), 1)
	assert_eq((events[0] as InputEventJoypadMotion).axis, JOY_AXIS_TRIGGER_RIGHT)
	assert_eq(BFBinding.fill("{prompt.t_hook}"), "RT")
	assert_eq(BFBinding.fill("{prompt.guard}"), "LT")


func test_bad_actions_are_refused() -> void:
	assert_eq(BF.api.input.register_action(HOOK, KEY_E), ERR_ALREADY_EXISTS)
	assert_eq(BF.api.input.register_action(&"jump", KEY_E), ERR_ALREADY_EXISTS)
	assert_eq(BF.api.input.register_action(&"Bad Name", KEY_E), ERR_INVALID_PARAMETER)
	assert_eq(BF.api.input.register_action(&"t_other", KEY_E, 999), ERR_INVALID_PARAMETER)
	assert_push_error_count(4)


func test_rebinding_with_the_mouse_and_the_options_file() -> void:
	var options: BFOptions = BFOptions.get_default()
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	assert_eq(options.rebind(&"attack", click), &"")
	click.button_index = MOUSE_BUTTON_RIGHT
	assert_eq(options.rebind(&"attack", click), HOOK, "the actions trade places")
	assert_eq(BFInputBindings.get_key(HOOK), BF.api.input.mouse(MOUSE_BUTTON_LEFT))
	BFInputBindings.custom_keys.clear()
	options.load_file()
	assert_eq(BFInputBindings.get_key(HOOK), BF.api.input.mouse(MOUSE_BUTTON_LEFT))
	assert_eq(BFInputBindings.get_key(&"attack"), BF.api.input.mouse(MOUSE_BUTTON_RIGHT))


func test_options_screen_lists_and_changes_it() -> void:
	var widget: BFControlsWidget = BFControlsWidget.new()
	add_child_autofree(widget)
	if widget._buttons.is_empty():
		widget._build()
	widget._refresh(0.0)
	assert_eq(widget._buttons[HOOK].text, "Hook:  Right Mouse")
	widget._waiting = HOOK
	var escape: InputEventKey = InputEventKey.new()
	escape.physical_keycode = KEY_ESCAPE
	escape.pressed = true
	widget._input(escape)
	assert_eq([widget._waiting, BFInputBindings.get_key(&"start")], [&"", KEY_ESCAPE], "Escape cancels")
	widget._waiting = HOOK
	escape.physical_keycode = KEY_E
	widget._input(escape)
	widget._refresh(0.0)
	assert_eq(widget._buttons[HOOK].text, "Hook:  E")


func test_ability_on_an_added_action() -> void:
	var dash: BFDashAbility = BFDashAbility.new()
	dash.input_action = HOOK
	BFTestLevel.character(&"t_one", [], [dash] as Array[BFAbility])
	BFTestLevel.character(&"t_two")
	_level = BFTestLevel.open(get_tree(), BFTestLevel.data(), [&"t_one", &"t_two"])
	await _bot.frames(10)
	watch_signals(BF.api.events)
	var used: Array[StringName] = []
	var note: Callable = func(event: BFEvent) -> void: used.append((event.data[&"ability"] as BFAbility).input_action)
	BF.api.events.subscribe(&"ability_used", note)
	await _bot.tap(&"special_alt")
	assert_eq(used.size(), 0)
	_click(MOUSE_BUTTON_RIGHT, true)
	await _bot.frames(3)
	_click(MOUSE_BUTTON_RIGHT, false)
	BF.api.events.unsubscribe(&"ability_used", note)
	assert_eq(used, [HOOK] as Array[StringName])
	assert_true(HOOK in Array(BFSuggest.new().get_options(&"input_action")).map(func(id: String) -> StringName: return StringName(id)))
