@tool
class_name BFImageWidget
extends BFWidget
## Picture or plain color.

@export var texture: Texture2D
@export var color: Color = Color.WHITE
@export var keep_aspect: bool = true
## Pictures side by side in the texture. Animations can change the frame.
@export_range(1, 64) var frames: int = 1
@export var frame: int = 0


func _refresh(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if texture == null:
		draw_rect(Rect2(Vector2.ZERO, size), color)
		return
	var extent: Vector2 = size
	if keep_aspect:
		var source: Vector2 = texture.get_size() / Vector2(frames, 1.0)
		extent = source * minf(size.x / source.x, size.y / source.y)
	var part: Vector2 = texture.get_size() / Vector2(frames, 1.0)
	draw_texture_rect_region(texture, Rect2((size - extent) * 0.5, extent), Rect2(Vector2(part.x * clampi(frame, 0, frames - 1), 0.0), part), color)
