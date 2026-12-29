@tool
class_name BFPaintFill
extends RefCounted
## The paint bucket: finds the area of one color around a point.

## Colors that differ less than this count as the same. The sum of red, green, blue and alpha, each from 0 to 255.
const TOLERANCE: int = 90


## The picture as it is seen: color of the part, ready-made prints and paint.
static func compose(color: Color, prints: Array, art: BFPrintArt, pixels: int, area: Rect2) -> Image:
	var size: Vector2i = BFPrintArt.get_image_size(pixels, area)
	var result: Image = Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	result.fill(Color(color, 1.0))
	for texture: Texture2D in prints:
		var layer: BFPrintLayer = BFPrintLayer.new()
		layer.shape = "image"
		layer.size = Vector2.ONE
		layer.image = texture
		BFPrintArt.draw_layer(result, layer, pixels, area)
	if art != null:
		result.blend_rect(art.render(pixels, area), Rect2i(Vector2i.ZERO, size), Vector2i.ZERO)
	return result


static func get_pixel(picture: Image, at: Vector2, area: Rect2) -> Vector2i:
	var place: Vector2 = (at - area.position) / area.size * Vector2(picture.get_size())
	return Vector2i(place.floor()).clamp(Vector2i.ZERO, picture.get_size() - Vector2i.ONE)


## A layer that covers the area around [param at], or null when it already has the color.
static func make_layer(picture: Image, at: Vector2, area: Rect2, color: Color) -> BFPrintLayer:
	var width: int = picture.get_width()
	var height: int = picture.get_height()
	var start: Vector2i = get_pixel(picture, at, area)
	if picture.get_pixelv(start).to_rgba32() == color.to_rgba32():
		return null
	var layer: BFPrintLayer = BFPrintLayer.new()
	layer.shape = "fill"
	layer.fill = color
	layer.rects = _to_rects(_find_runs(picture, start), Vector2(width, height), area)
	return layer


## Connected pixels as rows of [first, last] pairs.
static func _find_runs(picture: Image, start: Vector2i) -> Array[PackedInt32Array]:
	var width: int = picture.get_width()
	var height: int = picture.get_height()
	var pixels: PackedInt32Array = picture.get_data().to_int32_array()
	var wanted: int = pixels[start.y * width + start.x]
	# Pictures have few different colors, so every color is compared once.
	var known: Dictionary[int, bool] = {}
	var is_done: PackedByteArray = PackedByteArray()
	is_done.resize(width * height)
	var runs: Array[PackedInt32Array] = []
	for row: int in height:
		runs.append(PackedInt32Array())
	var todo: PackedInt32Array = PackedInt32Array([start.y * width + start.x])
	while not todo.is_empty():
		var place: int = todo[-1]
		todo.remove_at(todo.size() - 1)
		if is_done[place] == 1:
			continue
		@warning_ignore("integer_division")
		var row: int = place / width
		var begin: int = row * width
		var first: int = place
		while first > begin and is_done[first - 1] == 0 and _is_same(pixels[first - 1], wanted, known):
			first -= 1
		var last: int = place
		while last < begin + width - 1 and is_done[last + 1] == 0 and _is_same(pixels[last + 1], wanted, known):
			last += 1
		runs[row].append_array([first - begin, last - begin])
		var was_open: Array[bool] = [false, false]
		for at: int in range(first, last + 1):
			is_done[at] = 1
			for side: int in 2:
				var next: int = at - width if side == 0 else at + width
				var is_open: bool = next >= 0 and next < pixels.size() and is_done[next] == 0 and _is_same(pixels[next], wanted, known)
				if is_open and not was_open[side]:
					todo.append(next)
				was_open[side] = is_open
	return runs


static func _is_same(color: int, wanted: int, known: Dictionary[int, bool]) -> bool:
	if color == wanted:
		return true
	if not known.has(color):
		var difference: int = 0
		for shift: int in [0, 8, 16, 24]:
			difference += absi(((color >> shift) & 0xFF) - ((wanted >> shift) & 0xFF))
		known[color] = difference < TOLERANCE
	return known[color]


## Rows become rectangles, one pixel larger on every side so no thin line stays next to the edge.
static func _to_rects(runs: Array[PackedInt32Array], size: Vector2, area: Rect2) -> PackedFloat32Array:
	var result: PackedFloat32Array = PackedFloat32Array()
	var open: Dictionary[Vector2i, int] = {}
	for row: int in runs.size() + 1:
		var wide: Array[Vector2i] = []
		if row < runs.size():
			for near: int in range(maxi(row - 1, 0), mini(row + 2, runs.size())):
				for index: int in range(0, runs[near].size(), 2):
					wide.append(Vector2i(maxi(runs[near][index] - 1, 0), mini(runs[near][index + 1] + 1, int(size.x) - 1)))
			wide.sort()
		var merged: Dictionary[Vector2i, bool] = {}
		var current: Vector2i = Vector2i(-1, -1)
		for run: Vector2i in wide:
			if current.x >= 0 and run.x <= current.y + 1:
				current.y = maxi(current.y, run.y)
				continue
			if current.x >= 0:
				merged[current] = true
			current = run
		if current.x >= 0:
			merged[current] = true
		for run: Vector2i in open.keys():
			if not merged.has(run):
				var corner: Vector2 = Vector2(run.x, open[run]) / size * area.size + area.position
				var extent: Vector2 = Vector2(run.y - run.x + 1, row - open[run]) / size * area.size
				result.append_array([corner.x, corner.y, extent.x, extent.y])
				open.erase(run)
		for run: Vector2i in merged:
			if not open.has(run):
				open[run] = row
	return result
