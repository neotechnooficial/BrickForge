@tool
class_name BFHeartsWidget
extends BFWidget
## Hearts in a row, an arc or a grid. Any image can replace the heart.
## Becomes a bar with numbers when the game counts health in numbers.

## In half hearts, or in points.
@export var value: int = 8
@export var maximum: int = 8
@export var full: Texture2D
@export var half: Texture2D
@export var empty: Texture2D
@export var color: Color = Color("e8344a")
## Used when no picture is set.
@export_enum("heart", "shield", "star", "brick") var shape: String = "heart"
@export_enum("row", "arc", "grid") var layout: String = "row"
@export_range(1, 20) var columns: int = 5
@export_range(8.0, 128.0) var heart_size: float = 28.0


func _refresh(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if not BFHealthModel.get_default().uses_hearts():
		_draw_bar()
		return
	@warning_ignore("integer_division")
	var count: int = (maximum + 1) / 2
	for index: int in count:
		var place: Vector2 = Vector2(index * heart_size * 1.12, 0.0)
		if layout == "grid":
			@warning_ignore("integer_division")
			place = Vector2(index % columns, index / columns) * heart_size * 1.12
		elif layout == "arc":
			var angle: float = lerpf(-2.6, -0.5, float(index) / maxi(count - 1, 1))
			place = Vector2(cos(angle), sin(angle)) * heart_size * 2.2 + Vector2(2.2, 2.2) * heart_size
		_draw_heart(place, clampi(value - index * 2, 0, 2))


func _draw_bar() -> void:
	draw_style_box(look.make_panel(Color(0.05, 0.05, 0.08, 0.85)), Rect2(Vector2.ZERO, size))
	var inner: Rect2 = Rect2(Vector2(4.0, 4.0), size - Vector2(8.0, 8.0))
	inner.size.x *= clampf(float(value) / maxi(maximum, 1), 0.0, 1.0)
	draw_rect(inner, color)
	draw_rect(Rect2(inner.position, Vector2(inner.size.x, inner.size.y * 0.35)), color.lightened(0.3))
	var font: Font = get_theme_default_font()
	var text: String = BFHealthModel.get_default().get_text(value, maximum)
	var letters: int = maxi(int(size.y * 0.62), 8)
	var base: Vector2 = Vector2(0.0, (size.y + font.get_ascent(letters) - font.get_descent(letters)) * 0.5)
	draw_string_outline(font, base, text, HORIZONTAL_ALIGNMENT_CENTER, size.x, letters, maxi(int(letters * 0.3), 2), Color(0.05, 0.05, 0.08))
	draw_string(font, base, text, HORIZONTAL_ALIGNMENT_CENTER, size.x, letters, look.text_color)


func _draw_heart(place: Vector2, halves: int) -> void:
	var texture: Texture2D = [empty, half, full][halves]
	if full != null:
		if texture != null:
			draw_texture_rect(texture, Rect2(place, Vector2.ONE * heart_size), false)
		elif halves == 0:
			draw_texture_rect(full, Rect2(place, Vector2.ONE * heart_size), false, Color(0.2, 0.2, 0.25, 0.7))
		else:
			var source: Rect2 = Rect2(Vector2.ZERO, full.get_size() * Vector2(0.5, 1.0))
			draw_texture_rect(full, Rect2(place, Vector2.ONE * heart_size), false, Color(0.2, 0.2, 0.25, 0.7))
			draw_texture_rect_region(full, Rect2(place, Vector2(heart_size * 0.5, heart_size)), source)
		return
	draw_colored_polygon(make_shape(place, heart_size, 1.0, shape), Color(0.05, 0.05, 0.08, 0.9))
	draw_colored_polygon(make_shape(place + Vector2.ONE * heart_size * 0.09, heart_size * 0.82, 1.0, shape), Color(0.25, 0.25, 0.3))
	if halves > 0:
		draw_colored_polygon(make_shape(place + Vector2.ONE * heart_size * 0.09, heart_size * 0.82, halves * 0.5, shape), color)


## Outline of a heart or another shape, cut off at [param part] of its width.
static func make_shape(place: Vector2, extent: float, part: float, kind: String = "heart") -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	match kind:
		"shield":
			for corner: Vector2 in [Vector2(0.5, 0.0), Vector2(0.95, 0.14), Vector2(0.92, 0.55), Vector2(0.75, 0.82), Vector2(0.5, 1.0), Vector2(0.25, 0.82), Vector2(0.08, 0.55), Vector2(0.05, 0.14)] as Array[Vector2]:
				points.append(place + corner * extent)
		"star":
			for index: int in 10:
				points.append(place + (Vector2(0.5, 0.53) + Vector2.from_angle(index * PI / 5.0 - PI * 0.5) * (0.52 if index % 2 == 0 else 0.22)) * extent)
		"brick":
			for corner: Vector2 in [Vector2(0.0, 0.3), Vector2(0.12, 0.3), Vector2(0.12, 0.12), Vector2(0.42, 0.12), Vector2(0.42, 0.3), Vector2(0.58, 0.3), Vector2(0.58, 0.12), Vector2(0.88, 0.12), Vector2(0.88, 0.3), Vector2(1.0, 0.3), Vector2(1.0, 0.9), Vector2(0.0, 0.9)] as Array[Vector2]:
				points.append(place + corner * extent)
		_:
			for index: int in 32:
				var angle: float = index * TAU / 32.0
				var x: float = pow(sin(angle), 3.0) * 0.5 + 0.5
				var y: float = 0.5 - (13.0 * cos(angle) - 5.0 * cos(2.0 * angle) - 2.0 * cos(3.0 * angle) - cos(4.0 * angle)) / 34.0
				points.append(place + Vector2(x, y) * extent)
	if part < 1.0:
		var hull: Array[PackedVector2Array] = Geometry2D.intersect_polygons(points, PackedVector2Array([
			place + Vector2(-1.0, -1.0) * extent, place + Vector2(part - 0.001, -1.0) * extent,
			place + Vector2(part - 0.001, 2.0) * extent, place + Vector2(-1.0, 2.0) * extent,
		]))
		return hull[0] if not hull.is_empty() else points
	return points
