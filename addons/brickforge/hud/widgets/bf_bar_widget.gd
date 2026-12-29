@tool
class_name BFBarWidget
extends BFWidget
## Horizontal or vertical bar for health, meters and progress.

@export var value: float = 0.5
@export var maximum: float = 1.0
@export var color: Color = Color("f2b705")
@export var background: Color = Color(0.05, 0.05, 0.08, 0.8)
@export var is_vertical: bool = false
## Marks at these parts of the bar, for example boss phases.
@export var pips: PackedFloat32Array = PackedFloat32Array()

var _shown: float = 0.0


func _build() -> void:
	_shown = value


func _refresh(delta: float) -> void:
	_shown = lerpf(_shown, value, minf(delta * 8.0, 1.0))
	queue_redraw()


func _draw() -> void:
	draw_style_box(look.make_panel(background), Rect2(Vector2.ZERO, size))
	var part: float = clampf(_shown / maximum, 0.0, 1.0) if maximum > 0.0 else 0.0
	var inner: Rect2 = Rect2(Vector2(4.0, 4.0), size - Vector2(8.0, 8.0))
	if is_vertical:
		inner.position.y += inner.size.y * (1.0 - part)
		inner.size.y *= part
	else:
		inner.size.x *= part
	if part > 0.01:
		draw_rect(inner, color)
		draw_rect(Rect2(inner.position, Vector2(inner.size.x, inner.size.y * 0.35)), color.lightened(0.3))
	for pip: float in pips:
		draw_rect(Rect2(Vector2(4.0 + (size.x - 8.0) * pip - 1.0, 2.0), Vector2(2.0, size.y - 4.0)), Color.WHITE)
