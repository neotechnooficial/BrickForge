@tool
extends BFWidget
## Level and experience of the character. Bindings are not needed.

@export var color: Color = Color("5fd068")
@export var font_size: int = 16

var value: int = 1

var _share: float = 0.0


func _refresh(delta: float) -> void:
	var data_now: Variant = BF.api.hud.read_source(&"leveling", player_index)
	if data_now is Dictionary:
		value = int(data_now["level"])
		_share = lerpf(_share, float(data_now["share"]), minf(delta * 6.0, 1.0))
	queue_redraw()


func _draw() -> void:
	var font: Font = look.font if look.font != null else ThemeDB.fallback_font
	draw_string_outline(font, Vector2(0.0, font_size), tr("Level %d") % value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 4, look.outline_color)
	draw_string(font, Vector2(0.0, font_size), tr("Level %d") % value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, look.text_color)
	var bar: Rect2 = Rect2(0.0, font_size + 5.0, size.x, maxf(size.y - font_size - 5.0, 6.0))
	draw_rect(bar, Color(0.0, 0.0, 0.0, 0.6))
	draw_rect(Rect2(bar.position + Vector2(2.0, 2.0), Vector2((bar.size.x - 4.0) * _share, bar.size.y - 4.0)), color)
