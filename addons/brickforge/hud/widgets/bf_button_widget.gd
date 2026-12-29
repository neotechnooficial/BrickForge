@tool
class_name BFButtonWidget
extends BFWidget
## Button that runs an action, such as "goto:options", "play:level_1" or "back".

@export var text: String = "Button"
@export var action: String = ""
@export var icon: Texture2D
@export var disabled: bool = false
@export_range(6, 120) var font_size: int = 22
## Names of other widgets for gamepad navigation. Empty finds them automatically.
@export var focus_up: String = ""
@export var focus_down: String = ""
@export var focus_left: String = ""
@export var focus_right: String = ""

var _button: Button = Button.new()


func _build() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	_button.name = "Button_" + String(name)
	_button.set_anchors_preset(Control.PRESET_FULL_RECT)
	_button.add_theme_font_size_override(&"font_size", font_size)
	_button.pressed.connect(_on_pressed)
	_button.mouse_entered.connect(func() -> void:
		if not Engine.is_editor_hint():
			_button.grab_focus())
	_button.focus_entered.connect(func() -> void:
		if is_inside_tree() and not Engine.is_editor_hint():
			BFMenus.get_default().play_move_sound())
	add_child(_button)
	_refresh(0.0)
	_link_focus.call_deferred()


func _refresh(_delta: float) -> void:
	_button.text = BFBinding.fill(tr(text), player_index)
	_button.icon = icon
	_button.disabled = disabled
	_button.focus_mode = Control.FOCUS_NONE if disabled else Control.FOCUS_ALL


func _on_pressed() -> void:
	BFMenus.get_default().play_accept_sound()
	BFMenus.get_default().run_action(action)


func _link_focus() -> void:
	if not is_inside_tree():
		return
	for link: Array in [[focus_up, SIDE_TOP], [focus_down, SIDE_BOTTOM], [focus_left, SIDE_LEFT], [focus_right, SIDE_RIGHT]]:
		var other: Node = get_parent().find_child(str(link[0]).validate_node_name(), true, false) if not str(link[0]).is_empty() else null
		var target: Control = BFMenus._find_focusable(other) if other != null else null
		if target != null:
			_button.set_focus_neighbor(link[1] as Side, _button.get_path_to(target))
