@tool
class_name BFOptionWidget
extends BFWidget
## Base of controls for one option of the player, such as "music" or "fullscreen".

@export var option: String = "music"
@export var text: String = ""
@export_range(6, 80) var font_size: int = 20
## Part of the width for the name.
@export_range(0.1, 0.9, 0.05) var name_share: float = 0.5

var _label: Label = Label.new()
var _control: Control


func _build() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override(&"font_size", font_size)
	add_child(_label)
	_control = _make_control()
	_control.name = "Control_" + String(name)
	_control.focus_mode = Control.FOCUS_ALL
	_control.focus_entered.connect(func() -> void:
		if is_inside_tree() and not Engine.is_editor_hint():
			BFMenus.get_default().play_move_sound())
	_control.mouse_entered.connect(func() -> void:
		if not Engine.is_editor_hint():
			_control.grab_focus())
	add_child(_control)
	_refresh(0.0)


## Override: the control for the value.
func _make_control() -> Control:
	return Control.new()


## Override: shows the current value.
func _show_value(_value: Variant) -> void:
	pass


func _refresh(_delta: float) -> void:
	_label.text = tr(text if not text.is_empty() else option.capitalize())
	_label.position = Vector2(12.0, 0.0)
	_label.size = Vector2(size.x * name_share - 12.0, size.y)
	_control.position = Vector2(size.x * name_share, 0.0)
	_control.size = Vector2(size.x * (1.0 - name_share) - 10.0, size.y)
	var value: Variant = BFOptions.get_default().get_value(option)
	if value != null:
		_show_value(value)
	queue_redraw()


func store(value: Variant) -> void:
	BFOptions.get_default().set_value(option, value)


func _draw() -> void:
	if look != null:
		draw_style_box(look.make_panel(look.button_focus_color if _control.has_focus() else look.panel_color), Rect2(Vector2.ZERO, size))
