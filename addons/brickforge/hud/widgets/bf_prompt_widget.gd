@tool
class_name BFPromptWidget
extends BFWidget
## Picture of a key or gamepad button with a text. Changes with the device of the player.

@export var action: StringName = &"jump"
@export var text: String = ""
@export_range(6, 80) var font_size: int = 18

var value: String = ""


func _refresh(_delta: float) -> void:
	value = BFGlyphs.get_text(action, BFGlyphs.get_device(player_index))
	queue_redraw()


func _draw() -> void:
	var font: Font = look.font if look != null and look.font != null else ThemeDB.fallback_font
	draw_prompt(self, Vector2.ZERO, size.y, action, BFGlyphs.get_device(player_index), tr(text), font, font_size)


static func get_prompt_width(height: float, button: StringName, device: int, label: String, font: Font, letters: int) -> float:
	var key: float = maxf(font.get_string_size(BFGlyphs.get_text(button, device), HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x + 18.0, height)
	return key + (8.0 + font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x if not label.is_empty() else 0.0)


## Draws a key or button with a text on any canvas item.
static func draw_prompt(canvas: CanvasItem, corner: Vector2, height: float, button: StringName, device: int, label: String, font: Font, letters: int) -> void:
	var shown: String = BFGlyphs.get_text(button, device)
	var width: float = get_prompt_width(height, button, device, "", font, letters)
	var box: Rect2 = Rect2(corner, Vector2(width, height))
	if BFGlyphs.is_round(button, device):
		canvas.draw_circle(box.get_center(), height * 0.5, Color(0.05, 0.05, 0.08))
		canvas.draw_circle(box.get_center(), height * 0.44, BFGlyphs.get_color(button, device))
	else:
		var key: StyleBoxFlat = StyleBoxFlat.new()
		key.bg_color = BFGlyphs.get_color(button, device)
		key.border_color = Color(0.85, 0.87, 0.92)
		key.set_border_width_all(2)
		key.set_corner_radius_all(6)
		canvas.draw_style_box(key, box)
	var line: Vector2 = corner + Vector2(0.0, (height + font.get_ascent(letters) - font.get_descent(letters)) * 0.5)
	canvas.draw_string(font, line, shown, HORIZONTAL_ALIGNMENT_CENTER, width, letters)
	if not label.is_empty():
		canvas.draw_string_outline(font, line + Vector2(width + 8.0, 0.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, letters, 6, Color.BLACK)
		canvas.draw_string(font, line + Vector2(width + 8.0, 0.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, letters)
