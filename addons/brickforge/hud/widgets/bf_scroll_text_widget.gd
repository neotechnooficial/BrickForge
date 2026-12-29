@tool
class_name BFScrollTextWidget
extends BFWidget
## Long text that moves upwards, for the credits.

@export_multiline var text: String = "{credits.text}"
@export_range(0.0, 200.0) var speed: float = 40.0
@export_range(6, 80) var font_size: int = 18

var value: int = 0
var _label: Label = Label.new()
var _place: float = 0.0


func _build() -> void:
	clip_contents = true
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.add_theme_font_size_override(&"font_size", font_size)
	_label.text = BFBinding.fill(tr(text), player_index)
	add_child(_label)


func _refresh(delta: float) -> void:
	_label.size.x = size.x
	_place += delta * speed
	if _place > _label.size.y + size.y:
		_place = 0.0
	_label.position.y = size.y * 0.6 - _place
