@tool
class_name BFKeypadWidget
extends BFWidget
## Letters and digits for the code screen. Works with gamepad, mouse and keyboard.

const KEYS: String = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"

@export_range(4, 18) var columns: int = 9
@export_range(6, 80) var font_size: int = 22
## Runs for every key. The letter is added behind it.
@export var key_action: String = "code_key"

var value: int = 0


func _build() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	var grid: GridContainer = GridContainer.new()
	grid.columns = columns
	grid.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(grid)
	for key: String in KEYS:
		var button: Button = Button.new()
		button.name = "Key_" + key
		button.text = key
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.size_flags_vertical = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override(&"font_size", font_size)
		button.pressed.connect(_press.bind(key))
		button.mouse_entered.connect(button.grab_focus)
		grid.add_child(button)


func _press(key: String) -> void:
	BFMenus.get_default().play_move_sound()
	BFMenus.get_default().run_action("%s:%s" % [key_action, key])


func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or Engine.is_editor_hint():
		return
	var letter: String = char(key.unicode).to_upper() if key.unicode > 0 else ""
	if letter.length() == 1 and letter in KEYS:
		_press(letter)
		get_viewport().set_input_as_handled()
	elif key.keycode == KEY_BACKSPACE:
		BFMenus.get_default().run_action("code_delete")
		get_viewport().set_input_as_handled()
