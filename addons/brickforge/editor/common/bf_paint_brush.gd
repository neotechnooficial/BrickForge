@tool
class_name BFPaintBrush
extends RefCounted
## Paints on models in a 3D view. The owner gives it the parts and stores the finished pictures with undo.

enum Tool { NONE, PEN, LINE, ERASER, BUCKET, PICK }

## Finished pictures: key -> [BFPaintPart, side, BFPrintArt]. Keys come from [method BFPaintPart.get_key].
signal painted(changes: Dictionary[String, Array])
## The color, the tool or another setting changed.
signal settings_changed

var tool: Tool = Tool.NONE
var color: Color = Color("222222")
## Width of the lines in meters. A stud is 0.4 m apart from the next one.
var width: float = 0.03
## Also paints the other side of the model, at the YZ plane of [member mirror_space].
var mirror: bool = false
var mirror_space: Node3D
## Called with [origin, direction]. Returns the parts that may be hit, as [BFPaintPart] list.
var find_parts: Callable

class Stroke:
	extends RefCounted
	## Every part that shows this picture: [part, side].
	var users: Array[Array] = []
	var side: BFPaintSurface.PaintSide
	var base: BFPrintArt
	var picture: Image
	var texture: ImageTexture
	var layer: BFPrintLayer
	## Lane -> [number of the line, last sample].
	var lanes: Dictionary[int, Array] = {}


var _view: BFEditor3DView
var _strokes: Dictionary[String, Stroke] = {}
var _sample: int = 0
var _first: Vector2
var _last: Vector2
var _is_drawing: bool = false


func is_drawing() -> bool:
	return _is_drawing


func set_tool(new_tool: Tool) -> void:
	tool = new_tool
	settings_changed.emit()


func set_color(new_color: Color) -> void:
	color = new_color
	settings_changed.emit()


## Places are in pixels of the view. Returns true when a part was hit.
func press(view: BFEditor3DView, point: Vector2) -> bool:
	if tool == Tool.NONE:
		return false
	_view = view
	_strokes.clear()
	_first = point
	_last = point
	var found: Array = find(view.get_ray(point))
	if found.is_empty():
		return false
	match tool:
		Tool.PICK:
			var hit: BFPaintSurface.Hit = found[1]
			var picture: Image = _compose(found[0] as BFPaintPart, hit.side)
			set_color(picture.get_pixelv(BFPaintFill.get_pixel(picture, hit.unit, hit.side.area)))
		Tool.BUCKET:
			_fill()
		_:
			_is_drawing = true
			_add_samples(point)
			_show()
	return true


func drag(point: Vector2) -> void:
	if not _is_drawing or point.distance_to(_last) < 1.0:
		return
	if tool == Tool.LINE:
		for stroke: Stroke in _strokes.values():
			stroke.layer.lines = [] as Array[PackedVector2Array]
			stroke.lanes.clear()
		_last = _first
		_add_samples(_first)
	# Small steps, so lines follow the model between two mouse events.
	var steps: int = clampi(ceili(_last.distance_to(point) / 5.0), 1, 200)
	var from: Vector2 = _last
	for step: int in steps:
		_add_samples(from.lerp(point, (step + 1.0) / steps))
	_last = point
	_show()


func release() -> void:
	if not _is_drawing:
		return
	_is_drawing = false
	var changes: Dictionary[String, Array] = {}
	for key: String in _strokes:
		var stroke: Stroke = _strokes[key]
		if not stroke.layer.lines.is_empty():
			var before: BFPrintArt = stroke.base if stroke.base != null else BFPrintArt.new()
			changes[key] = [stroke.users[0][0], stroke.users[0][1], before.with_layer(stroke.layer)]
	_strokes.clear()
	if not changes.is_empty():
		painted.emit(changes)


## [part, hit, all parts] of the closest place on a ray, or an empty list.
func find(ray: Array[Vector3]) -> Array:
	var parts: Array[BFPaintPart] = find_parts.call(ray[0], ray[1])
	var best: Array = []
	var nearest: float = INF
	for part: BFPaintPart in parts:
		var back: Transform3D = part.node.global_transform.affine_inverse()
		var hit: BFPaintSurface.Hit = part.get_surface().cast(back * ray[0], back.basis * ray[1])
		if hit == null:
			continue
		var distance: float = ray[0].distance_to(part.node.global_transform * hit.point)
		if distance < nearest:
			nearest = distance
			best = [part, hit, parts]
	return best


func _get_rays(point: Vector2) -> Array[Array]:
	var ray: Array[Vector3] = _view.get_ray(point)
	var rays: Array[Array] = [ray]
	if mirror:
		var space: Transform3D = mirror_space.global_transform if mirror_space != null else Transform3D.IDENTITY
		var flip: Transform3D = space * Transform3D(Basis.from_scale(Vector3(-1.0, 1.0, 1.0)), Vector3.ZERO) * space.affine_inverse()
		rays.append([flip * ray[0], flip.basis * ray[1]] as Array[Vector3])
	return rays


func _add_samples(point: Vector2) -> void:
	_sample += 1
	var rays: Array[Array] = _get_rays(point)
	for pointer: int in rays.size():
		var found: Array = find(rays[pointer] as Array[Vector3])
		if found.is_empty():
			continue
		var part: BFPaintPart = found[0]
		var radius: float = width * 0.5 / part.node.global_transform.basis.get_scale().x
		for touched: Array in part.get_surface().find_touched(found[1] as BFPaintSurface.Hit, radius):
			var stroke: Stroke = _get_stroke(part, touched[0] as BFPaintSurface.PaintSide, found[2] as Array[BFPaintPart], radius)
			_add_point(stroke, pointer * 3 + (touched[2] as int), touched[1] as Vector2)


func _add_point(stroke: Stroke, lane: int, unit: Vector2) -> void:
	var lines: Array[PackedVector2Array] = stroke.layer.lines
	if stroke.lanes.has(lane) and stroke.lanes[lane][1] == _sample - 1:
		var number: int = stroke.lanes[lane][0]
		var line: PackedVector2Array = lines[number]
		stroke.lanes[lane][1] = _sample
		var jump: float = unit.x - line[-1].x
		if stroke.side.wrap > 0.0 and absf(jump) > stroke.side.wrap * 0.5:
			# Over the seam at the back: the line leaves on one edge and comes in at the other.
			var around: Vector2 = Vector2(signf(jump) * stroke.side.wrap, 0.0)
			var entry: PackedVector2Array = PackedVector2Array([line[-1] + around, unit])
			line.append(unit - around)
			lines[number] = line
			lines.append(entry)
			stroke.lanes[lane][0] = lines.size() - 1
			return
		if line[-1].distance_to(unit) > stroke.layer.outline_width * 0.12:
			line.append(unit)
			lines[number] = line
		return
	lines.append(PackedVector2Array([unit]))
	stroke.lanes[lane] = [lines.size() - 1, _sample]


func _get_stroke(part: BFPaintPart, side: BFPaintSurface.PaintSide, parts: Array[BFPaintPart], radius: float) -> Stroke:
	var key: String = part.get_key(side.id)
	if _strokes.has(key):
		return _strokes[key]
	var stroke: Stroke = Stroke.new()
	stroke.side = side
	stroke.base = part.arts.get(side.id)
	for other: BFPaintPart in parts:
		for id: StringName in other.keys:
			if other.keys[id] == key:
				stroke.users.append([other, id])
	if stroke.users.is_empty():
		stroke.users.append([part, side.id])
	stroke.layer = BFPrintLayer.new()
	stroke.layer.shape = "drawing"
	stroke.layer.outline = color
	stroke.layer.outline_width = side.to_width(radius * 2.0)
	stroke.layer.erase = tool == Tool.ERASER
	_strokes[key] = stroke
	return stroke


## Shows the unfinished strokes.
func _show() -> void:
	for stroke: Stroke in _strokes.values():
		if stroke.picture == null:
			var size: Vector2i = BFPrintArt.get_image_size(stroke.side.pixels, stroke.side.area)
			stroke.picture = stroke.base.render(stroke.side.pixels, stroke.side.area) if stroke.base != null else Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
		var picture: Image = stroke.picture.duplicate() as Image
		BFPrintArt.draw_layer(picture, stroke.layer, stroke.side.pixels, stroke.side.area)
		picture.fix_alpha_edges()
		if stroke.texture == null:
			stroke.texture = ImageTexture.create_from_image(picture)
		else:
			stroke.texture.update(picture)
		for user: Array in stroke.users:
			(user[0] as BFPaintPart).show_texture(user[1] as StringName, stroke.texture)


func _compose(part: BFPaintPart, side: BFPaintSurface.PaintSide) -> Image:
	return BFPaintFill.compose(part.color, part.prints.get(side.id, []) as Array, part.arts.get(side.id), side.pixels, side.area)


func _fill() -> void:
	var changes: Dictionary[String, Array] = {}
	for ray: Array[Vector3] in _get_rays(_first):
		var found: Array = find(ray)
		if found.is_empty():
			continue
		var part: BFPaintPart = found[0]
		var hit: BFPaintSurface.Hit = found[1]
		var key: String = part.get_key(hit.side.id)
		var before: BFPrintArt = changes[key][2] if changes.has(key) else part.arts.get(hit.side.id)
		var picture: Image = BFPaintFill.compose(part.color, part.prints.get(hit.side.id, []) as Array, before, hit.side.pixels, hit.side.area)
		var layer: BFPrintLayer = BFPaintFill.make_layer(picture, hit.unit, hit.side.area, color)
		if layer != null:
			changes[key] = [part, hit.side.id, (before if before != null else BFPrintArt.new()).with_layer(layer)]
	if not changes.is_empty():
		painted.emit(changes)
