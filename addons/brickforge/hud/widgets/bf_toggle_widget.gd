@tool
class_name BFToggleWidget
extends BFOptionWidget
## On and off.


func _make_control() -> Control:
	var button: CheckButton = CheckButton.new()
	button.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	for style: StringName in [&"normal", &"hover", &"pressed", &"focus", &"hover_pressed"] as Array[StringName]:
		button.add_theme_stylebox_override(style, StyleBoxEmpty.new())
	button.toggled.connect(store)
	return button


func _show_value(value: Variant) -> void:
	var button: CheckButton = _control as CheckButton
	button.set_pressed_no_signal(value == true)
	button.text = tr("On") if value == true else tr("Off")
