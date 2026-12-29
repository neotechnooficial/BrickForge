@tool
class_name BFLabelWidget
extends BFWidget
## Text. It may contain data: "Studs {level.studs|number}".

@export_multiline var text: String = "Text"
@export_range(6, 120) var font_size: int = 20
## White uses the text color of the theme.
@export var color: Color = Color.WHITE
@export_enum("left", "center", "right") var align: String = "left"
@export var wrap: bool = false
## Uses the title font of the theme.
@export var is_title: bool = false

var value: String = ""
var _label: Label = Label.new()


func _build() -> void:
	_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if is_title and look.title_font != null:
		_label.add_theme_font_override(&"font", look.title_font)
	add_child(_label)
	_refresh(0.0)


func _refresh(_delta: float) -> void:
	value = BFBinding.fill(tr(text), player_index)
	_label.text = value
	_label.horizontal_alignment = {"left": HORIZONTAL_ALIGNMENT_LEFT, "center": HORIZONTAL_ALIGNMENT_CENTER, "right": HORIZONTAL_ALIGNMENT_RIGHT}[align]
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wrap else TextServer.AUTOWRAP_OFF
	_label.add_theme_font_size_override(&"font_size", font_size)
	_label.add_theme_color_override(&"font_color", color if color != Color.WHITE else look.text_color)
