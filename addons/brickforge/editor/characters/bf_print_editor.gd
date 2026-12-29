@tool
class_name BFPrintEditor
extends VBoxContainer
## Layered painter for one side of a body part. Drag shapes, or draw with the tools of the brush.

## The finished print. The owner stores it with undo.
signal art_changed(art: BFPrintArt)

const SHAPES: Array[Array] = [
	["Rectangle", "rectangle"], ["Circle", "ellipse"], ["Triangle", "triangle"], ["Star", "star"], ["Heart", "heart"], ["Text", "text"], ["Print", "pattern"], ["Image…", "image"],
]

## Color of the figure below the print.
var background: Color = Color.RED
## Ready-made prints below the painted one.
var below: Array = []
## The side that is painted, or null for a plain square.
var side: BFPaintSurface.PaintSide
## Shared with the 3D view.
var brush: BFPaintBrush = BFPaintBrush.new()
var art: BFPrintArt = BFPrintArt.new()
var selected: int = -1

var _canvas: Control = Control.new()
var _layers: ItemList = ItemList.new()
var _fields: VBoxContainer = VBoxContainer.new()
var _outline: Mesh
var _stroke: BFPrintLayer
## Kept while it is on the screen. A canvas shows white when its picture is freed.
var _stroke_texture: ImageTexture
var _drag_from: Vector2 = Vector2.INF
var _drag_corner: bool = false
var _drag_art: BFPrintArt


func _ready() -> void:
	var tools: HFlowContainer = HFlowContainer.new()
	for shape: Array in SHAPES:
		tools.add_child(BFEditorUI.button("+ %s" % shape[0], add_shape.bind(shape[1])))
	add_child(tools)
	add_child(BFPaintBar.new(brush, "Move", "Drag shapes in the picture. Click the figure to choose a part"))
	_canvas.custom_minimum_size = Vector2.ONE * 280.0 * BFEditorUI.scale()
	_canvas.clip_contents = true
	_canvas.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_canvas.focus_mode = Control.FOCUS_ALL
	_canvas.draw.connect(_draw_canvas)
	_canvas.gui_input.connect(_on_canvas_input)
	add_child(_canvas)
	add_child(BFEditorUI.row([
		BFEditorUI.button("↑", move_layer.bind(1), "Bring to front"), BFEditorUI.button("↓", move_layer.bind(-1), "Send to back"),
		BFEditorUI.button("Copy", copy_layer), BFEditorUI.button("Delete", delete_layer), BFEditorUI.button("Clear all", func() -> void: _store([] as Array[BFPrintLayer], -1)),
	]))
	_layers.custom_minimum_size.y = 110.0 * BFEditorUI.scale()
	_layers.item_selected.connect(func(index: int) -> void: select(_layers.item_count - 1 - index))
	add_child(_layers)
	add_child(_fields)
	brush.settings_changed.connect(_canvas.queue_redraw)


## [param new_outline] is the shape of the side, see [method BFPaintSurface.get_flat_mesh].
func edit(new_art: BFPrintArt, color: Color, prints_below: Array, new_side: BFPaintSurface.PaintSide = null, new_outline: Mesh = null) -> void:
	art = new_art if new_art != null else BFPrintArt.new()
	background = color
	below = prints_below
	side = new_side
	_outline = new_outline
	var shape: Vector2 = get_area().size * (side.size if side != null else Vector2.ONE)
	_canvas.custom_minimum_size = shape * minf(400.0 / shape.x, 300.0 / shape.y) * BFEditorUI.scale()
	selected = mini(selected, art.layers.size() - 1)
	_refresh()


## Everything that can be painted, in units.
func get_area() -> Rect2:
	return side.area if side != null else BFPaintSurface.UNIT


func _get_pixels() -> int:
	return side.pixels if side != null else 256


func _to_unit(place: Vector2) -> Vector2:
	return get_area().position + place / _canvas.size * get_area().size


func _to_canvas(unit: Vector2) -> Vector2:
	return (unit - get_area().position) / get_area().size * _canvas.size


func select(index: int) -> void:
	selected = index
	_refresh()


func _refresh() -> void:
	_layers.clear()
	# The top layer comes first, like in other paint programs.
	for index: int in range(art.layers.size() - 1, -1, -1):
		var layer: BFPrintLayer = art.layers[index]
		_layers.add_item(layer.text if layer.shape == "text" and not layer.text.is_empty() else ("Eraser" if layer.erase else (layer.pattern if layer.shape == "pattern" else layer.shape).capitalize()))
		if index == selected:
			_layers.select(_layers.item_count - 1)
	BFEditorUI.clear(_fields)
	if selected >= 0:
		var panel: BFPropertyPanel = BFPropertyPanel.new()
		panel.suggest = func(property: StringName) -> PackedStringArray:
			return PackedStringArray(BFFigurePrints.TORSOS.keys() + BFFigurePrints.FACES.keys()) if property == &"pattern" else PackedStringArray()
		_fields.add_child(panel)
		panel.show_object(art.layers[selected], _get_hidden(art.layers[selected].shape))
		panel.value_changed.connect(func(property: StringName, value: Variant) -> void: set_layer_value(property, value))
	_canvas.queue_redraw()


static func _get_hidden(shape: String) -> Array[StringName]:
	var hidden: Array[StringName] = [&"shape", &"lines", &"erase", &"rects"]
	if shape != "text":
		hidden.append(&"text")
	if shape != "image":
		hidden.append(&"image")
	if shape != "pattern":
		hidden.append(&"pattern")
	if shape != "rectangle":
		hidden.append(&"roundness")
	if shape == "drawing":
		hidden.append_array([&"position", &"size", &"rotation", &"fill"])
	if shape == "fill":
		hidden.append_array([&"position", &"size", &"rotation", &"outline", &"outline_width"])
	if shape in ["image", "pattern"]:
		hidden.append_array([&"outline", &"outline_width"])
	if shape == "image":
		hidden.append_array([&"rotation", &"fill"])
	return hidden


# --- Changes -----------------------------------------------------------------------------------

func _copy_layers() -> Array[BFPrintLayer]:
	var result: Array[BFPrintLayer] = []
	for layer: BFPrintLayer in art.layers:
		result.append(layer.duplicate() as BFPrintLayer)
	return result


func _store(layers: Array[BFPrintLayer], select_index: int) -> void:
	var changed: BFPrintArt = BFPrintArt.new()
	changed.layers = layers
	art = changed
	selected = mini(select_index, layers.size() - 1)
	_refresh()
	art_changed.emit(changed)


func add_shape(shape: String) -> void:
	var layer: BFPrintLayer = BFPrintLayer.new()
	layer.shape = shape
	layer.mirror = brush.mirror
	if layer.mirror:
		layer.position.x = 0.25
	match shape:
		"text":
			layer.text = "Hero"
			layer.size = Vector2(0.6, 0.2)
		"pattern":
			layer.size = Vector2.ONE
		"image":
			BFEditorUI.ask_file(self, ["*.png,*.jpg,*.webp,*.svg ; Images"], false, func(path: String) -> void:
				layer.image = load(path) as Texture2D
				if layer.image != null:
					var size: Vector2 = layer.image.get_size()
					layer.size = size / maxf(size.x, size.y) * 0.5
					add_layer(layer))
			return
	add_layer(layer)


func add_layer(layer: BFPrintLayer) -> void:
	var layers: Array[BFPrintLayer] = _copy_layers()
	layers.append(layer)
	_store(layers, layers.size() - 1)


func set_layer_value(property: StringName, value: Variant) -> void:
	if selected >= 0:
		var layers: Array[BFPrintLayer] = _copy_layers()
		layers[selected].set(property, value)
		_store(layers, selected)


func move_layer(step: int) -> void:
	var to: int = selected + step
	if selected < 0 or to < 0 or to >= art.layers.size():
		return
	var layers: Array[BFPrintLayer] = _copy_layers()
	var moved: BFPrintLayer = layers.pop_at(selected)
	layers.insert(to, moved)
	_store(layers, to)


func copy_layer() -> void:
	if selected >= 0:
		var layer: BFPrintLayer = art.layers[selected].duplicate() as BFPrintLayer
		layer.move(Vector2(0.05, 0.05))
		add_layer(layer)


func delete_layer() -> void:
	if selected >= 0:
		var layers: Array[BFPrintLayer] = _copy_layers()
		layers.remove_at(selected)
		_store(layers, selected)


# --- Canvas ------------------------------------------------------------------------------------

func _draw_canvas() -> void:
	var size: Vector2 = _canvas.size
	var whole: Rect2 = Rect2(Vector2.ZERO, size)
	if _outline != null:
		_canvas.draw_rect(whole, Color(0.0, 0.0, 0.0, 0.35))
		_canvas.draw_mesh(_outline, null, Transform2D(0.0, size / get_area().size, 0.0, _to_canvas(Vector2.ZERO)), background)
	else:
		_canvas.draw_rect(whole, background)
	for texture: Texture2D in below:
		_canvas.draw_texture_rect(texture, Rect2(_to_canvas(Vector2.ZERO), size / get_area().size), false)
	var shown: BFPrintArt = _drag_art if _drag_art != null else art
	if _stroke != null:
		shown = art.with_layer(_stroke)
		var picture: Image = shown.render(_get_pixels(), get_area())
		picture.fix_alpha_edges()
		_stroke_texture = ImageTexture.create_from_image(picture)
		_canvas.draw_texture_rect(_stroke_texture, whole, false)
	else:
		var texture: Texture2D = shown.get_texture(_get_pixels(), get_area())
		if texture != null:
			_canvas.draw_texture_rect(texture, whole, false)
	var middle: float = _to_canvas(Vector2(0.5, 0.0)).x
	_canvas.draw_dashed_line(Vector2(middle, 0.0), Vector2(middle, size.y), Color(1.0, 1.0, 1.0, 0.35))
	if selected >= 0 and selected < shown.layers.size() and brush.tool == BFPaintBrush.Tool.NONE:
		var box: Rect2 = shown.layers[selected].get_rect()
		var corner: Vector2 = _to_canvas(box.position)
		_canvas.draw_rect(Rect2(corner, _to_canvas(box.end) - corner), Color.WHITE, false, 1.5)
		if _can_resize(shown.layers[selected]):
			_canvas.draw_rect(Rect2(_to_canvas(box.end) - Vector2.ONE * 5.0, Vector2.ONE * 10.0), Color.WHITE)


static func _can_resize(layer: BFPrintLayer) -> bool:
	return layer.shape not in ["drawing", "fill"]


func _on_canvas_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var click: InputEventMouseButton = event
		if click.button_index != MOUSE_BUTTON_LEFT:
			return
		if click.pressed:
			_canvas.grab_focus()
			press(_to_unit(click.position))
		else:
			release()
		_canvas.accept_event()
	elif event is InputEventMouseMotion:
		drag(_to_unit((event as InputEventMouseMotion).position))
	elif event is InputEventKey and event.is_pressed() and (event as InputEventKey).keycode == KEY_DELETE:
		delete_layer()
		_canvas.accept_event()


## Places are in units.
func press(point: Vector2) -> void:
	match brush.tool:
		BFPaintBrush.Tool.PEN, BFPaintBrush.Tool.LINE, BFPaintBrush.Tool.ERASER:
			_stroke = BFPrintLayer.new()
			_stroke.shape = "drawing"
			_stroke.outline = brush.color
			_stroke.outline_width = side.to_width(brush.width) if side != null else brush.width
			_stroke.erase = brush.tool == BFPaintBrush.Tool.ERASER
			_stroke.mirror = brush.mirror
			_stroke.lines = [PackedVector2Array([point])] as Array[PackedVector2Array]
			_canvas.queue_redraw()
			return
		BFPaintBrush.Tool.BUCKET, BFPaintBrush.Tool.PICK:
			var picture: Image = BFPaintFill.compose(background, below, art, _get_pixels(), get_area())
			if brush.tool == BFPaintBrush.Tool.PICK:
				brush.set_color(picture.get_pixelv(BFPaintFill.get_pixel(picture, point, get_area())))
				return
			var layer: BFPrintLayer = BFPaintFill.make_layer(picture, point, get_area(), brush.color)
			if layer != null:
				layer.mirror = brush.mirror
				add_layer(layer)
			return
	if selected >= 0 and _can_resize(art.layers[selected]) and _to_canvas(art.layers[selected].get_rect().end).distance_to(_to_canvas(point)) < 14.0:
		_drag_corner = true
		_drag_from = point
		return
	_drag_corner = false
	for index: int in range(art.layers.size() - 1, -1, -1):
		if art.layers[index].get_rect().has_point(point):
			select(index)
			_drag_from = point
			return
	select(-1)


func drag(point: Vector2) -> void:
	if _stroke != null:
		var line: PackedVector2Array = _stroke.lines[0]
		if brush.tool == BFPaintBrush.Tool.LINE:
			line = PackedVector2Array([line[0], point])
		elif line[-1].distance_to(point) > 0.008:
			line.append(point)
		_stroke.lines = [line] as Array[PackedVector2Array]
		_canvas.queue_redraw()
	elif _drag_from != Vector2.INF and selected >= 0:
		_drag_art = BFPrintArt.new()
		_drag_art.layers = _copy_layers()
		var layer: BFPrintLayer = _drag_art.layers[selected]
		if _drag_corner:
			layer.size = ((point - layer.position) * 2.0).abs().clampf(0.03, 4.0)
		else:
			layer.move(point - _drag_from)
			# Snap to the middle.
			if _can_resize(layer) and absf(layer.position.x - 0.5) < 0.02:
				layer.position.x = 0.5
		_canvas.queue_redraw()


func release() -> void:
	if _stroke != null:
		var changed: BFPrintArt = art.with_layer(_stroke)
		_stroke = null
		_store(changed.layers, changed.layers.size() - 1)
	elif _drag_art != null:
		var layers: Array[BFPrintLayer] = _drag_art.layers
		_drag_art = null
		_store(layers, selected)
	_drag_from = Vector2.INF


func set_pen(on: bool) -> void:
	brush.set_tool(BFPaintBrush.Tool.PEN if on else BFPaintBrush.Tool.NONE)
