@tool
class_name BFSubtitleWidget
extends BFWidget
## What characters say. Players can switch subtitles off.

@export_range(6, 80) var font_size: int = 22
@export var speaker_color: Color = Color("ffd23c")
@export var background: Color = Color(0.0, 0.0, 0.0, 0.55)

var value: String = ""
var _text: RichTextLabel = RichTextLabel.new()


func _build() -> void:
	_text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	_text.bbcode_enabled = false
	_text.scroll_active = false
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_text.add_theme_font_size_override(&"normal_font_size", font_size)
	add_child(_text)


func _refresh(_delta: float) -> void:
	var line: Variant = BFBinding.read("subtitle", player_index)
	var words: String = str((line as Dictionary).get("text", "")) if line is Dictionary else ""
	if words == value:
		return
	value = words
	_text.clear()
	if not words.is_empty():
		_text.push_paragraph(HORIZONTAL_ALIGNMENT_CENTER)
		var speaker: String = str((line as Dictionary).get("speaker", ""))
		if not speaker.is_empty():
			_text.push_color(speaker_color)
			_text.add_text(tr(speaker) + ": ")
			_text.pop()
		_text.add_text(words)
		_text.pop()
	queue_redraw()


func _draw() -> void:
	if not value.is_empty():
		draw_style_box(look.make_panel(background), Rect2(Vector2.ZERO, size))
