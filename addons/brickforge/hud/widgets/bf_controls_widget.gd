@tool
class_name BFControlsWidget
extends BFWidget
## List of all controls. Choose one and press the new key, mouse button or gamepad button. Escape cancels.

const NAMES: Dictionary[StringName, String] = {
	&"move_up": "Move up", &"move_down": "Move down", &"move_left": "Move left", &"move_right": "Move right", &"jump": "Jump", &"attack": "Attack",
	&"special": "Special", &"special_alt": "Tools and spells", &"guard": "Dodge and block", &"swap": "Swap character", &"character_wheel": "Choose character", &"start": "Pause", &"leave_vehicle": "Get out of a vehicle",
}

@export_enum("keyboard", "gamepad") var device: String = "keyboard"
@export_range(1, 4) var columns: int = 2
@export_range(6, 80) var font_size: int = 18

var value: int = 0
var _waiting: StringName = &""
var _buttons: Dictionary[StringName, Button] = {}


func _build() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	var grid: GridContainer = GridContainer.new()
	grid.columns = columns
	grid.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(grid)
	var actions: Array[StringName] = NAMES.keys()
	actions.append_array(BF.api.input.get_actions() if BF.api != null else [] as Array[StringName])
	for action: StringName in actions:
		# Sticks of gamepads stay as they are.
		if device == "gamepad" and BFInputBindings.get_button(action) < 0:
			continue
		var button: Button = Button.new()
		button.name = "Control_" + String(action)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.size_flags_vertical = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override(&"font_size", font_size)
		button.pressed.connect(func() -> void: set_deferred(&"_waiting", action))
		button.mouse_entered.connect(func() -> void:
			if _waiting.is_empty() and not Engine.is_editor_hint():
				button.grab_focus())
		grid.add_child(button)
		_buttons[action] = button


func _refresh(_delta: float) -> void:
	for action: StringName in _buttons:
		var shown: String = BFGlyphs.get_text(action, BFPlayer.KEYBOARD if device == "keyboard" else 0)
		_buttons[action].text = "%s:  %s" % [tr(_get_title(action)), tr("press…") if action == _waiting else shown]


static func _get_title(action: StringName) -> String:
	return NAMES[action] if NAMES.has(action) else BF.api.input.get_action(action).display_name


func _input(event: InputEvent) -> void:
	if _waiting.is_empty() or not event.is_pressed() or event.is_echo():
		return
	var pressed: Array = BFInputBindings.read_event(event)
	if pressed.is_empty():
		return
	var is_cancel: bool = pressed[0] == KEY_ESCAPE and not pressed[1] and _waiting != &"start"
	if not is_cancel and bool(pressed[1]) == (device == "gamepad"):
		BFOptions.get_default().rebind(_waiting, event)
	_waiting = &""
	get_viewport().set_input_as_handled()
