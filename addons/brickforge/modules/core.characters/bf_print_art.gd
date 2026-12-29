@tool
class_name BFPrintArt
extends Resource
## A print made of layers, painted in the Character Editor. It is drawn sharp at any size.

const UNITS: float = 128.0

@export var layers: Array[BFPrintLayer] = []

static var _textures: Dictionary[String, ImageTexture] = {}


## [param pixels] is the size of one unit. [param area] is the part that is drawn, in units.
func get_texture(pixels: int = 256, area: Rect2 = Rect2(0.0, 0.0, 1.0, 1.0)) -> Texture2D:
	if layers.is_empty():
		return null
	var key: String = "%d%s" % [pixels, area]
	for piece: Array in _get_pieces():
		var layer: BFPrintLayer = piece[1] as BFPrintLayer if piece[0] == "image" else null
		key += str(piece) if layer == null else "|%s%s%s" % [layer.image.get_rid().get_id(), layer.get_rect(), layer.mirror]
	if not _textures.has(key):
		var image: Image = render(pixels, area)
		# Empty pixels are black. Without this, prints get a dark border.
		image.fix_alpha_edges()
		image.generate_mipmaps()
		_textures[key] = ImageTexture.create_from_image(image)
	return _textures[key]


static func get_image_size(pixels: int, area: Rect2) -> Vector2i:
	return Vector2i((area.size * pixels).round()).clampi(1, 4096)


func render(pixels: int, area: Rect2 = Rect2(0.0, 0.0, 1.0, 1.0)) -> Image:
	var size: Vector2i = get_image_size(pixels, area)
	var result: Image = Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	for piece: Array in _get_pieces():
		_draw_piece(result, piece, pixels, area)
	return result


## Draws one more layer on a finished picture.
static func draw_layer(target: Image, layer: BFPrintLayer, pixels: int, area: Rect2) -> void:
	if layer.shape == "image":
		if layer.image != null:
			_blend_image(target, layer, pixels, area)
	else:
		_draw_piece(target, ["erase" if layer.erase else "draw", _draw(layer)], pixels, area)


static func _draw_piece(target: Image, piece: Array, pixels: int, area: Rect2) -> void:
	if piece[0] == "image":
		_blend_image(target, piece[1] as BFPrintLayer, pixels, area)
		return
	var size: Vector2i = target.get_size()
	var drawn: Image = Image.new()
	var svg: String = "<svg xmlns='http://www.w3.org/2000/svg' viewBox='%.4f %.4f %.4f %.4f' width='%d' height='%d' preserveAspectRatio='none'>%s</svg>" % [
		area.position.x * UNITS, area.position.y * UNITS, area.size.x * UNITS, area.size.y * UNITS, size.x, size.y, piece[1]]
	if drawn.load_svg_from_string(svg, 1.0) != OK:
		return
	drawn.convert(Image.FORMAT_RGBA8)
	if piece[0] == "erase":
		var empty: Image = Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
		target.blit_rect_mask(empty, drawn, Rect2i(Vector2i.ZERO, size), Vector2i.ZERO)
	else:
		target.blend_rect(drawn, Rect2i(Vector2i.ZERO, size), Vector2i.ZERO)


## A copy with one more layer. Lines with the same pen join the drawing at the top.
func with_layer(layer: BFPrintLayer) -> BFPrintArt:
	var result: BFPrintArt = BFPrintArt.new()
	result.layers = layers.duplicate()
	var top: BFPrintLayer = layers[-1] if not layers.is_empty() else null
	if top != null and layer.shape == "drawing" and top.shape == "drawing" and top.outline == layer.outline and top.erase == layer.erase and top.mirror == layer.mirror and is_equal_approx(top.outline_width, layer.outline_width):
		var joined: BFPrintLayer = top.duplicate() as BFPrintLayer
		var lines: Array[PackedVector2Array] = top.lines.duplicate()
		lines.append_array(layer.lines)
		joined.lines = lines
		result.layers[-1] = joined
	else:
		result.layers.append(layer)
	return result


## Neighboring shapes share one SVG: ["draw", svg]. Erasers and images stand alone: ["erase", svg], ["image", layer].
func _get_pieces() -> Array[Array]:
	var result: Array[Array] = []
	for layer: BFPrintLayer in layers:
		if layer == null:
			continue
		if layer.shape == "image":
			if layer.image != null:
				result.append(["image", layer])
			continue
		var kind: String = "erase" if layer.erase else "draw"
		if result.is_empty() or result[-1][0] != kind:
			result.append([kind, ""])
		result[-1][1] += _draw(layer)
	return result


static func _blend_image(target: Image, layer: BFPrintLayer, pixels: int, area: Rect2) -> void:
	var source: Image = layer.image.get_image()
	if source == null:
		return
	source = source.duplicate() as Image
	if source.is_compressed() and source.decompress() != OK:
		return
	source.convert(Image.FORMAT_RGBA8)
	source.clear_mipmaps()
	var size: Vector2i = Vector2i((layer.size * pixels).round()).clampi(1, pixels * 2)
	source.fix_alpha_edges()
	source.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
	target.blend_rect(source, Rect2i(Vector2i.ZERO, size), Vector2i(((layer.position - layer.size * 0.5 - area.position) * pixels).round()))
	if layer.mirror:
		source.flip_x()
		var other: Vector2 = Vector2(1.0 - layer.position.x, layer.position.y)
		target.blend_rect(source, Rect2i(Vector2i.ZERO, size), Vector2i(((other - layer.size * 0.5 - area.position) * pixels).round()))


static func _draw(layer: BFPrintLayer) -> String:
	var shape: String = _get_shape(layer)
	if shape.is_empty():
		return ""
	if layer.shape in ["drawing", "fill"]:
		return shape + ("<g transform='translate(128 0) scale(-1 1)'>%s</g>" % shape if layer.mirror else "")
	var at: Vector2 = layer.position * UNITS
	var result: String = "<g transform='translate(%.2f %.2f) rotate(%.1f)'>%s</g>" % [at.x, at.y, layer.rotation, shape]
	if layer.mirror:
		# Text stays readable on the other side.
		var flip: String = "" if layer.shape == "text" else " scale(-1 1)"
		result += "<g transform='translate(%.2f %.2f)%s rotate(%.1f)'>%s</g>" % [UNITS - at.x, at.y, flip, layer.rotation, shape]
	return result


static func _get_paint(layer: BFPrintLayer) -> String:
	var paint: String = "fill='#%s' fill-opacity='%.3f' fill-rule='nonzero'" % [layer.fill.to_html(false), layer.fill.a]
	if layer.outline_width > 0.0:
		paint += " stroke='#%s' stroke-opacity='%.3f' stroke-width='%.2f' stroke-linejoin='round'" % [layer.outline.to_html(false), layer.outline.a, layer.outline_width * UNITS]
	return paint


## The shape around its own center.
static func _get_shape(layer: BFPrintLayer) -> String:
	var half: Vector2 = layer.size * UNITS * 0.5
	var paint: String = _get_paint(layer)
	match layer.shape:
		"rectangle":
			return "<rect x='%.2f' y='%.2f' width='%.2f' height='%.2f' rx='%.2f' %s/>" % [-half.x, -half.y, half.x * 2.0, half.y * 2.0, minf(half.x, half.y) * layer.roundness, paint]
		"ellipse":
			return "<ellipse cx='0' cy='0' rx='%.2f' ry='%.2f' %s/>" % [half.x, half.y, paint]
		"triangle":
			return _polygon([Vector2(0, -1), Vector2(1, 1), Vector2(-1, 1)], half, paint)
		"star":
			var points: Array[Vector2] = []
			for index: int in 10:
				points.append(Vector2.UP.rotated(index * PI / 5.0) * (1.0 if index % 2 == 0 else 0.42))
			return _polygon(points, half, paint)
		"heart":
			return "<path d='M0 %.2f C%.2f %.2f %.2f %.2f 0 %.2f C%.2f %.2f %.2f %.2f 0 %.2fZ' %s/>" % [
				half.y, -half.x * 2.0, -half.y * 0.1, -half.x * 0.9, -half.y * 1.7, -half.y * 0.5, half.x * 0.9, -half.y * 1.7, half.x * 2.0, -half.y * 0.1, half.y, paint]
		"drawing":
			return _get_drawing(layer)
		"fill":
			var path: String = ""
			for at: int in range(0, layer.rects.size() - 3, 4):
				var width: float = layer.rects[at + 2] * UNITS
				path += "M%.3f %.3fh%.3fv%.3fh%.3fz" % [layer.rects[at] * UNITS, layer.rects[at + 1] * UNITS, width, layer.rects[at + 3] * UNITS, -width]
			return "<path d='%s' fill='#%s' fill-opacity='%.3f'/>" % [path, layer.fill.to_html(false), layer.fill.a]
		"text":
			return _get_text(layer, half, paint)
		"pattern":
			var svg: String = BFFigurePrints.get_shapes(layer.pattern, layer.fill)
			return "<g transform='scale(%.4f %.4f) translate(-64 -64)'>%s</g>" % [layer.size.x, layer.size.y, svg]
	return ""


static func _polygon(points: Array[Vector2], half: Vector2, paint: String) -> String:
	var words: PackedStringArray = PackedStringArray()
	for point: Vector2 in points:
		words.append("%.2f,%.2f" % [point.x * half.x, point.y * half.y])
	return "<polygon points='%s' %s/>" % [" ".join(words), paint]


static func _get_drawing(layer: BFPrintLayer) -> String:
	var result: String = ""
	for line: PackedVector2Array in layer.lines:
		if line.is_empty():
			continue
		var path: String = ""
		for index: int in line.size():
			path += "%s%.2f %.2f " % ["M" if index == 0 else "L", line[index].x * UNITS, line[index].y * UNITS]
		if line.size() == 1:
			path += "l0.01 0"
		result += "<path d='%s' fill='none' stroke='#%s' stroke-opacity='%.3f' stroke-width='%.2f' stroke-linecap='round' stroke-linejoin='round'/>" % [
			path, layer.outline.to_html(false), layer.outline.a, maxf(layer.outline_width, 0.01) * UNITS]
	return result


## Letters as outlines, stretched to the size of the layer.
static func _get_text(layer: BFPrintLayer, half: Vector2, paint: String) -> String:
	if layer.text.strip_edges().is_empty():
		return ""
	var line: TextLine = TextLine.new()
	line.add_string(layer.text, ThemeDB.fallback_font, 64)
	var server: TextServer = TextServerManager.get_primary_interface()
	var path: String = ""
	var pen: Vector2 = Vector2.ZERO
	var points: PackedVector2Array = PackedVector2Array()
	for glyph: Dictionary in server.shaped_text_get_glyphs(line.get_rid()):
		var shift: Vector2 = pen + (glyph["offset"] as Vector2)
		pen.x += float(glyph["advance"])
		if not (glyph["font_rid"] as RID).is_valid():
			continue
		var outline: Dictionary = server.font_get_glyph_contours(glyph["font_rid"] as RID, glyph["font_size"] as int, glyph["index"] as int)
		if outline.is_empty():
			continue
		var from: int = 0
		for to: int in outline["contours"] as PackedInt32Array:
			path += _get_contour(outline["points"] as PackedVector3Array, from, to, shift, points)
			from = to + 1
	if points.is_empty():
		return ""
	var box: Rect2 = Rect2(points[0], Vector2.ZERO)
	for point: Vector2 in points:
		box = box.expand(point)
	var stretch: float = minf(half.x * 2.0 / maxf(box.size.x, 1.0), half.y * 2.0 / maxf(box.size.y, 1.0))
	if layer.outline_width > 0.0:
		paint = paint.replace("stroke-width='%.2f'" % (layer.outline_width * UNITS), "stroke-width='%.2f'" % (layer.outline_width * UNITS / stretch))
	var middle: Vector2 = box.get_center()
	return "<g transform='scale(%.4f) translate(%.2f %.2f)'><path d='%s' %s/></g>" % [stretch, -middle.x, -middle.y, path, paint]


## One closed outline of a letter. z holds the kind of point: 1 on the line, 0 quadratic, 2 cubic handle.
static func _get_contour(points: PackedVector3Array, from: int, to: int, shift: Vector2, all: PackedVector2Array) -> String:
	var count: int = to - from + 1
	if count < 2:
		return ""
	var read: Callable = func(index: int) -> Vector2:
		var point: Vector3 = points[from + posmod(index, count)]
		return Vector2(point.x, point.y) + shift
	var kind: Callable = func(index: int) -> int: return int(points[from + posmod(index, count)].z)
	var first: int = 0
	while first < count and kind.call(first) != TextServer.CONTOUR_CURVE_TAG_ON:
		first += 1
	var start: Vector2
	if first == count:
		first = 0
		start = ((read.call(-1) as Vector2) + (read.call(0) as Vector2)) * 0.5
	else:
		start = read.call(first)
		first += 1
	all.append(start)
	var path: String = "M%.2f %.2f" % [start.x, start.y]
	var index: int = first
	var end: int = first + count - (1 if start == read.call(first - 1) else 0)
	while index < end:
		var point: Vector2 = read.call(index)
		all.append(point)
		match kind.call(index):
			TextServer.CONTOUR_CURVE_TAG_ON:
				path += "L%.2f %.2f" % [point.x, point.y]
			TextServer.CONTOUR_CURVE_TAG_OFF_CUBIC:
				var second: Vector2 = read.call(index + 1)
				var last: Vector2 = read.call(index + 2) if index + 2 < end else start
				path += "C%.2f %.2f %.2f %.2f %.2f %.2f" % [point.x, point.y, second.x, second.y, last.x, last.y]
				index += 2
			_:
				var next: Vector2 = read.call(index + 1) if index + 1 < end else start
				if index + 1 < end and kind.call(index + 1) == TextServer.CONTOUR_CURVE_TAG_ON:
					index += 1
				elif index + 1 < end:
					next = (point + next) * 0.5
				path += "Q%.2f %.2f %.2f %.2f" % [point.x, point.y, next.x, next.y]
		index += 1
	return path + "Z"
