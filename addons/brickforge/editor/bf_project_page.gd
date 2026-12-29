@tool
class_name BFProjectPage
extends TabContainer
## Game settings, window, and the default controls.

## Shown on other pages, so they are left out here.
const HIDDEN: Array[StringName] = [&"character_screen", &"character_screen", &"enabled_modules", &"disabled_modules", &"module_settings", &"default_keys", &"default_buttons"]
## Name on this page -> project setting of Godot.
const WINDOW: Dictionary[StringName, String] = {
	&"icon": "application/config/icon", &"splash_picture": "application/boot_splash/image", &"splash_color": "application/boot_splash/bg_color",
	&"window_width": "display/window/size/viewport_width", &"window_height": "display/window/size/viewport_height",
}
const PICTURE: String = "*.png,*.svg,*.webp,*.jpg"
const JOY_NAMES: Dictionary[int, String] = {
	JOY_BUTTON_A: "A / Cross", JOY_BUTTON_B: "B / Circle", JOY_BUTTON_X: "X / Square", JOY_BUTTON_Y: "Y / Triangle", JOY_BUTTON_BACK: "Back",
	JOY_BUTTON_START: "Start", JOY_BUTTON_LEFT_STICK: "Left stick", JOY_BUTTON_RIGHT_STICK: "Right stick",
	JOY_BUTTON_LEFT_SHOULDER: "Left shoulder", JOY_BUTTON_RIGHT_SHOULDER: "Right shoulder",
	JOY_BUTTON_DPAD_UP: "D-pad up", JOY_BUTTON_DPAD_DOWN: "D-pad down", JOY_BUTTON_DPAD_LEFT: "D-pad left", JOY_BUTTON_DPAD_RIGHT: "D-pad right",
	BFInputBindings.TRIGGER_LEFT: "Left trigger", BFInputBindings.TRIGGER_RIGHT: "Right trigger",
}

var undo_redo: EditorUndoRedoManager
var config: BFGameConfig
## Tests use another file.
var config_path: String = BFGameConfig.DEFAULT_PATH
var history: BFEditHistory

var _rules: BFPropertyPanel = BFPropertyPanel.new()
var _window: BFPropertyPanel = BFPropertyPanel.new()
var _controls: GridContainer = GridContainer.new()
var _status: Label = BFEditorUI.label("", true)
var _window_values: Dictionary[StringName, Variant] = {}
## [action, &"default_keys" or &"default_buttons"] while the page waits for a key.
var _waiting: Array[StringName] = []


func _ready() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	config = BF.api.config
	history = BFEditHistory.new(undo_redo)
	history.context = config
	_rules.suggest = BFSuggest.new().get_options
	_rules.value_changed.connect(change_setting)
	_add_tab("Game", _rules, [BFEditorUI.button("▶ Run Game", run_game)])
	_window.value_changed.connect(change_window)
	_add_tab("Window and Icon", _window, [])
	_controls.columns = 3
	_controls.add_theme_constant_override(&"h_separation", 24)
	_add_tab("Controls", _controls, [BFEditorUI.button("Reset to defaults", reset_controls)])
	for setting: StringName in WINDOW:
		_window_values[setting] = ProjectSettings.get_setting(WINDOW[setting])
	refresh()


func _add_tab(title: String, content: Control, buttons: Array[Control]) -> void:
	var box: VBoxContainer = VBoxContainer.new()
	box.name = title
	var bar: Array[Control] = [BFEditorUI.button("Save", save)]
	bar.append_array(buttons)
	box.add_child(BFEditorUI.row(bar))
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(BFEditorUI.scroll(content))
	add_child(box)


func refresh() -> void:
	_rules.show_object(config, HIDDEN)
	_window.show_properties([
		{"name": &"icon", "type": TYPE_STRING, "hint": PROPERTY_HINT_FILE, "hint_string": PICTURE, "usage": PROPERTY_USAGE_DEFAULT},
		{"name": &"splash_picture", "type": TYPE_STRING, "hint": PROPERTY_HINT_FILE, "hint_string": PICTURE, "usage": PROPERTY_USAGE_DEFAULT},
		{"name": &"splash_color", "type": TYPE_COLOR, "hint": PROPERTY_HINT_NONE, "hint_string": "", "usage": PROPERTY_USAGE_DEFAULT},
		{"name": &"window_width", "type": TYPE_INT, "hint": PROPERTY_HINT_RANGE, "hint_string": "640,7680,1", "usage": PROPERTY_USAGE_DEFAULT},
		{"name": &"window_height", "type": TYPE_INT, "hint": PROPERTY_HINT_RANGE, "hint_string": "360,4320,1", "usage": PROPERTY_USAGE_DEFAULT},
	] as Array[Dictionary], func(id: StringName) -> Variant: return _window_values.get(id),
		[], {"splash_picture": "Shown while the game starts. Empty shows only the color.", "window_width": "Size of the menus and the HUD. The picture follows the screen of the player."})
	_fill_controls()


func change_setting(property: StringName, value: Variant) -> void:
	history.set_value("Change %s" % String(property).capitalize(), config, property, value, _queue_refresh)


func change_window(property: StringName, value: Variant) -> void:
	history.commit("Change %s" % String(property).capitalize(), _set_window.bind(property, value), _set_window.bind(property, _window_values.get(property)))


func _set_window(property: StringName, value: Variant) -> void:
	_window_values[property] = value
	_queue_refresh()


## Fields must not disappear while they still handle their own click.
func _queue_refresh() -> void:
	BFHealthModel.apply_settings(config)
	refresh.call_deferred()


func save() -> void:
	if BFEditorUI.save_resource(config, config_path) != OK:
		_status.text = "The game settings could not be saved."
		return
	# Tests must not change the project they run in.
	if config_path == BFGameConfig.DEFAULT_PATH:
		ProjectSettings.set_setting("application/config/name", config.game_name)
		for setting: StringName in WINDOW:
			ProjectSettings.set_setting(WINDOW[setting], _window_values[setting])
		ProjectSettings.save()


func run_game() -> void:
	save()
	EditorInterface.play_main_scene()


# --- Controls ----------------------------------------------------------------------------------

func _fill_controls() -> void:
	BFEditorUI.clear(_controls)
	for title: String in ["Action", "Keyboard and Mouse", "Gamepad"]:
		_controls.add_child(BFEditorUI.heading(title))
	for action: StringName in BFInputBindings.get_actions():
		var added: BFInputApi.Action = BF.api.input.get_action(action)
		_controls.add_child(BFEditorUI.label(added.display_name if added != null else String(action).capitalize()))
		_controls.add_child(_make_key_button(action, &"default_keys", BFInputBindings.get_key_name(get_control(action, &"default_keys"))))
		var button: int = get_control(action, &"default_buttons")
		if BFInputBindings.AXES.has(action):
			_controls.add_child(BFEditorUI.label("Stick", true))
		else:
			_controls.add_child(_make_key_button(action, &"default_buttons", JOY_NAMES.get(button, "Button %d" % button if button >= 0 else "") as String))


func _make_key_button(action: StringName, table: StringName, text: String) -> Button:
	var is_waiting: bool = _waiting == ([action, table] as Array[StringName])
	return BFEditorUI.button("Press a key…" if is_waiting else (text if not text.is_empty() else "None"), func() -> void:
		_waiting = [action, table]
		_queue_refresh(), "Click, then press the new key or button. Escape cancels")


func get_control(action: StringName, table: StringName) -> int:
	var chosen: Dictionary[StringName, int] = config.get(table)
	if chosen.has(action):
		return chosen[action]
	var read: Callable = get_control.bind(table)
	if table == &"default_keys":
		return BFInputBindings.find_free(action, BFInputBindings.get_default_key(action), BFInputBindings.SPARE_KEYS, read)
	return BFInputBindings.find_free(action, BFInputBindings.get_default_button(action), BFInputBindings.SPARE_BUTTONS, read)


## Two actions never share a key: the other action gets the old one.
func set_control(action: StringName, table: StringName, code: int) -> void:
	var before: Dictionary[StringName, int] = (config.get(table) as Dictionary[StringName, int]).duplicate()
	var after: Dictionary[StringName, int] = before.duplicate()
	for other: StringName in BFInputBindings.get_actions():
		if other != action and get_control(other, table) == code:
			after[other] = get_control(action, table)
	after[action] = code
	history.commit("Change controls", _store_controls.bind(table, after), _store_controls.bind(table, before))


func _store_controls(table: StringName, values: Dictionary[StringName, int]) -> void:
	config.set(table, values)
	_queue_refresh()


func reset_controls() -> void:
	for table: StringName in [&"default_keys", &"default_buttons"] as Array[StringName]:
		var empty: Dictionary[StringName, int] = {}
		history.commit("Reset controls", _store_controls.bind(table, empty), _store_controls.bind(table, config.get(table)))


func _input(event: InputEvent) -> void:
	if _waiting.is_empty() or not is_visible_in_tree() or not event.is_pressed():
		return
	var pressed: Array = BFInputBindings.read_event(event)
	if pressed.is_empty():
		return
	var is_cancel: bool = pressed[0] == KEY_ESCAPE and not pressed[1] and _waiting[0] != &"start"
	if not is_cancel and bool(pressed[1]) == (_waiting[1] == &"default_buttons"):
		set_control(_waiting[0], _waiting[1], pressed[0])
	_waiting.clear()
	_queue_refresh()
	get_viewport().set_input_as_handled()
