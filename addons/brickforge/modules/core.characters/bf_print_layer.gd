@tool
class_name BFPrintLayer
extends Resource
## One shape, text or image of a [BFPrintArt]. Places and sizes go from 0 to 1.

@export_enum("rectangle", "ellipse", "triangle", "star", "heart", "drawing", "text", "pattern", "image") var shape: String = "rectangle"
@export var position: Vector2 = Vector2(0.5, 0.5)
@export var size: Vector2 = Vector2(0.3, 0.3)
## In degrees. Images are not turned.
@export_range(-180.0, 180.0, 1.0) var rotation: float = 0.0
@export var fill: Color = Color("e8c547")
@export var outline: Color = Color("222222")
@export_range(0.0, 0.1, 0.002) var outline_width: float = 0.0
## Shows a second copy on the other side.
@export var mirror: bool = false
## Rounds the corners of rectangles.
@export_range(0.0, 1.0, 0.05) var roundness: float = 0.0
@export var text: String = ""
## Built-in print, such as "armor" or "smile".
@export var pattern: String = "armor"
@export var image: Texture2D
## Lines of a drawing. Every line is a list of points.
@export var lines: Array[PackedVector2Array] = []


## Rough box of the layer, used to select it.
func get_rect() -> Rect2:
	if shape != "drawing" or lines.is_empty():
		return Rect2(position - size * 0.5, size)
	var box: Rect2 = Rect2(lines[0][0], Vector2.ZERO)
	for line: PackedVector2Array in lines:
		for point: Vector2 in line:
			box = box.expand(point)
	return box.grow(maxf(outline_width, 0.02))


func move(offset: Vector2) -> void:
	if shape != "drawing":
		position += offset
		return
	var moved: Array[PackedVector2Array] = []
	for line: PackedVector2Array in lines:
		var points: PackedVector2Array = PackedVector2Array()
		for point: Vector2 in line:
			points.append(point + offset)
		moved.append(points)
	lines = moved
