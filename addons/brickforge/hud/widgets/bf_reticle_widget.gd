@tool
class_name BFReticleWidget
extends BFWidget
## Crosshair. Use "visible if" to show it only while aiming, for example in vehicles.

@export_enum("cross", "circle", "dot", "brackets") var shape: String = "cross"
@export var color: Color = Color(1.0, 1.0, 1.0, 0.85)
@export_range(1.0, 10.0) var thickness: float = 3.0
@export var texture: Texture2D


func _refresh(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if texture != null:
		draw_texture_rect(texture, Rect2(Vector2.ZERO, size), false, color)
		return
	var center: Vector2 = size * 0.5
	var radius: float = minf(size.x, size.y) * 0.5
	match shape:
		"cross":
			for index: int in 4:
				var way: Vector2 = Vector2.from_angle(index * PI * 0.5)
				draw_line(center + way * radius * 0.35, center + way * radius, color, thickness)
		"circle":
			draw_arc(center, radius - thickness, 0.0, TAU, 32, color, thickness)
			draw_circle(center, thickness, color)
		"dot":
			draw_circle(center, radius * 0.4, color)
		_:
			for index: int in 4:
				var corner: Vector2 = Vector2(-1.0 if index % 2 == 0 else 1.0, -1.0 if index < 2 else 1.0)
				var point: Vector2 = center + corner * (radius - thickness)
				draw_line(point, point - Vector2(corner.x * radius * 0.5, 0.0), color, thickness)
				draw_line(point, point - Vector2(0.0, corner.y * radius * 0.5), color, thickness)
