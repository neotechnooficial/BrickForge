@tool
class_name BFMessageWidget
extends BFWidget
## Short messages. Other systems use BFHud.show_message().

@export_range(6, 120) var font_size: int = 24

var value: String = ""
var _label: Label = Label.new()


func _build() -> void:
	_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.add_theme_font_size_override(&"font_size", font_size)
	add_child(_label)


func _refresh(_delta: float) -> void:
	value = BFHud.message
	_label.text = value
