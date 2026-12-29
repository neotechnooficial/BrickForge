@tool
class_name BFChoiceWidget
extends BFOptionWidget
## Steps through the choices of an option, such as the language. Left and right work too.


func _make_control() -> Control:
	var button: Button = Button.new()
	for style: StringName in [&"normal", &"hover", &"pressed", &"focus"] as Array[StringName]:
		button.add_theme_stylebox_override(style, StyleBoxEmpty.new())
	button.pressed.connect(_change.bind(1))
	button.gui_input.connect(func(event: InputEvent) -> void:
		for entry: Array in [[&"ui_left", -1], [&"ui_right", 1]]:
			if event.is_action_pressed(entry[0] as StringName):
				_change(int(entry[1]))
				button.accept_event())
	return button


func _change(direction: int) -> void:
	var choices: PackedStringArray = BFOptions.get_default().get_choices(option)
	if not choices.is_empty():
		store(choices[posmod(choices.find(str(BFOptions.get_default().get_value(option))) + direction, choices.size())])


func _show_value(value: Variant) -> void:
	(_control as Button).text = "◀  %s  ▶" % tr(BFOptions.get_choice_name(option, str(value)))
