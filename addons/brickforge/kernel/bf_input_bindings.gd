@tool
class_name BFInputBindings
extends RefCounted
## Default controls for keyboard, mouse and gamepad. Every player gets a private copy of each action.
## Codes: a key, or [constant MOUSE] + a mouse button. A gamepad button, or one of the two triggers.

const DEADZONE: float = 0.25
## Added to the number of a mouse button. No key is that large.
const MOUSE: int = 0x40000000
const TRIGGER_LEFT: int = 104
const TRIGGER_RIGHT: int = 105

## Action -> physical key.
const KEYS: Dictionary[StringName, Key] = {
	&"move_left": KEY_A, &"move_right": KEY_D, &"move_up": KEY_W, &"move_down": KEY_S,
	&"jump": KEY_SPACE, &"attack": KEY_J, &"special": KEY_K, &"special_alt": KEY_L, &"guard": KEY_SHIFT,
	&"swap": KEY_Q, &"character_wheel": KEY_TAB, &"start": KEY_ESCAPE, &"leave_vehicle": KEY_E,
}
const BUTTONS: Dictionary[StringName, int] = {
	&"jump": JOY_BUTTON_A, &"attack": JOY_BUTTON_X, &"special": JOY_BUTTON_B,
	&"special_alt": JOY_BUTTON_RIGHT_SHOULDER, &"swap": JOY_BUTTON_Y,
	&"character_wheel": JOY_BUTTON_LEFT_SHOULDER, &"start": JOY_BUTTON_START, &"guard": TRIGGER_LEFT,
	&"leave_vehicle": JOY_BUTTON_DPAD_DOWN,
}
## Used by "leave_vehicle" when a game made before 1.6 already uses the key or button for something else.
const SPARE_KEYS: Array[int] = [KEY_F, KEY_X, KEY_C, KEY_V]
const SPARE_BUTTONS: Array[int] = [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_BACK]
## Action -> [axis, direction].
const AXES: Dictionary[StringName, Array] = {
	&"move_left": [JOY_AXIS_LEFT_X, -1.0], &"move_right": [JOY_AXIS_LEFT_X, 1.0],
	&"move_up": [JOY_AXIS_LEFT_Y, -1.0], &"move_down": [JOY_AXIS_LEFT_Y, 1.0],
}

const MOUSE_NAMES: Dictionary[int, String] = {
	MOUSE_BUTTON_LEFT: "Left Mouse", MOUSE_BUTTON_RIGHT: "Right Mouse", MOUSE_BUTTON_MIDDLE: "Middle Mouse",
	MOUSE_BUTTON_WHEEL_UP: "Wheel Up", MOUSE_BUTTON_WHEEL_DOWN: "Wheel Down", MOUSE_BUTTON_XBUTTON1: "Mouse 4", MOUSE_BUTTON_XBUTTON2: "Mouse 5",
}


## Defaults of this game, from its settings: action -> key or button.
static var project_keys: Dictionary[StringName, int] = {}
static var project_buttons: Dictionary[StringName, int] = {}
## Choices of the player: action -> key or button. Empty uses the defaults above.
static var custom_keys: Dictionary[StringName, int] = {}
static var custom_buttons: Dictionary[StringName, int] = {}


## The actions of BrickForge and those added with [method BFInputApi.register_action].
static func get_actions() -> Array[StringName]:
	if BF.api != null and BF.api.input != null:
		return BF.api.input.get_all_actions()
	return KEYS.keys()


static func _get_added(action: StringName) -> BFInputApi.Action:
	return BF.api.input.get_action(action) if BF.api != null and BF.api.input != null else null


## Before the changes of the game and the player.
static func get_default_key(action: StringName) -> int:
	var added: BFInputApi.Action = _get_added(action)
	return added.key if added != null else KEYS.get(action, KEY_NONE) as int


static func get_default_button(action: StringName) -> int:
	var added: BFInputApi.Action = _get_added(action)
	return added.button if added != null else BUTTONS.get(action, -1) as int


static func get_key(action: StringName) -> int:
	if custom_keys.has(action) or project_keys.has(action):
		return custom_keys.get(action, project_keys.get(action, KEY_NONE))
	return find_free(action, get_default_key(action), SPARE_KEYS, get_key)


## The usual key or button, or a spare one when another action already has it. [param read] returns the key of an action.
static func find_free(action: StringName, standard: int, spare: Array[int], read: Callable) -> int:
	if action != &"leave_vehicle":
		return standard
	var taken: Array = get_actions().filter(func(other: StringName) -> bool: return other != action).map(read)
	for code: int in [standard] + spare:
		if code not in taken:
			return code
	return standard


## -1 when the action uses a stick, or nothing.
static func get_button(action: StringName) -> int:
	if custom_buttons.has(action) or project_buttons.has(action):
		return custom_buttons.get(action, project_buttons.get(action, -1))
	return find_free(action, get_default_button(action), SPARE_BUTTONS, get_button)


static func is_mouse(key: int) -> bool:
	return key > MOUSE and key <= MOUSE + MOUSE_BUTTON_XBUTTON2


static func is_valid_key(key: int) -> bool:
	return is_mouse(key) or (key >= KEY_NONE and key < MOUSE)


static func is_valid_button(button: int) -> bool:
	return button in [TRIGGER_LEFT, TRIGGER_RIGHT] or (button >= -1 and button < JOY_BUTTON_MAX)


## Name of a key or mouse button for people, such as "E" or "Right Mouse". Empty when nothing is set.
static func get_key_name(key: int) -> String:
	if is_mouse(key):
		return MOUSE_NAMES.get(key - MOUSE, "Mouse %d" % (key - MOUSE))
	return OS.get_keycode_string(key as Key) if key > 0 else ""


## [code of the key or button, whether it belongs to a gamepad]. Empty for other events.
static func read_event(event: InputEvent) -> Array:
	if event is InputEventKey:
		var key: InputEventKey = event
		return [key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode, false]
	if event is InputEventMouseButton:
		return [MOUSE + (event as InputEventMouseButton).button_index, false]
	if event is InputEventJoypadButton:
		return [(event as InputEventJoypadButton).button_index, true]
	var motion: InputEventJoypadMotion = event as InputEventJoypadMotion
	if motion != null and motion.axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT] and motion.axis_value > 0.5:
		return [TRIGGER_LEFT if motion.axis == JOY_AXIS_TRIGGER_LEFT else TRIGGER_RIGHT, true]
	return []


## Applies changed controls to all players.
static func refresh(players: Array[BFPlayer]) -> void:
	for player: BFPlayer in players:
		apply(player.index, player.device)


static func action_name(player_index: int, action: StringName) -> StringName:
	return StringName("bf_p%d_%s" % [player_index, action])


## Creates the InputMap actions of one player for one device.
static func apply(player_index: int, device: int) -> void:
	for action: StringName in get_actions():
		var full_name: StringName = action_name(player_index, action)
		if InputMap.has_action(full_name):
			InputMap.erase_action(full_name)
		InputMap.add_action(full_name, DEADZONE)
		for event: InputEvent in _events_for(action, device):
			InputMap.action_add_event(full_name, event)


static func remove(player_index: int) -> void:
	for action: StringName in get_actions():
		var full_name: StringName = action_name(player_index, action)
		if InputMap.has_action(full_name):
			InputMap.erase_action(full_name)


static func _events_for(action: StringName, device: int) -> Array[InputEvent]:
	var events: Array[InputEvent] = []
	if device == BFPlayer.KEYBOARD:
		if is_mouse(get_key(action)):
			var click: InputEventMouseButton = InputEventMouseButton.new()
			click.button_index = (get_key(action) - MOUSE) as MouseButton
			click.device = -1
			events.append(click)
		elif get_key(action) != KEY_NONE:
			var key: InputEventKey = InputEventKey.new()
			key.physical_keycode = get_key(action) as Key
			key.device = -1
			events.append(key)
		return events
	if get_button(action) in [TRIGGER_LEFT, TRIGGER_RIGHT]:
		var trigger: InputEventJoypadMotion = InputEventJoypadMotion.new()
		trigger.axis = JOY_AXIS_TRIGGER_LEFT if get_button(action) == TRIGGER_LEFT else JOY_AXIS_TRIGGER_RIGHT
		trigger.axis_value = 1.0
		trigger.device = device
		events.append(trigger)
	elif get_button(action) >= 0:
		var button: InputEventJoypadButton = InputEventJoypadButton.new()
		button.button_index = get_button(action) as JoyButton
		button.device = device
		events.append(button)
	if AXES.has(action):
		var motion: InputEventJoypadMotion = InputEventJoypadMotion.new()
		motion.axis = AXES[action][0]
		motion.axis_value = AXES[action][1]
		motion.device = device
		events.append(motion)
	return events
