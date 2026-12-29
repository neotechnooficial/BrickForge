@tool
class_name BFPrintEditor
extends VBoxContainer
## Layered painter for prints on torso, back, legs and face. Drag shapes, or draw with the pen.

## The finished print. The owner stores it with undo.
signal art_changed(art: BFPrintArt)

const SHAPES: Array[Array] = [
	["Rectangle", "rectangle"], ["Circle", "ellipse"], ["Triangle", "triangle"], ["Star", "star"], ["Heart", "heart"], ["Text", "text"], ["Print", "pattern"], ["Image…", "image"],
]

## Color of the figure below the print.
var background: Color = Color.RED
## Print of the figure that lies below the painted one, or null.
var below: Texture2D
var art: BFPrintArt = BFPrintArt.new()
var selected: int = -1
var pen_width: float = 0.03
var pen_color: Color = Color("222222")

var _canvas: Control = Control.new()
var _layers: ItemList = ItemList.new()
var _fields: VBoxContainer = VBoxContainer.new()
var _pen: Button
var _pen_mirror: CheckBox = CheckBox.new()
var _stroke: BFPrintLayer
var _drag_from: Vector2 = Vector2.INF
var _drag_corner: bool = false
var _drag_art: BFPrintArt


func _ready() -> void:
	var tools: HFlowContainer = HFlowContainer.new()
	for shape: Array in SHAPES:
		tools.add_child(BFEditorUI.button("+ %s" % shape[0], add_shape.bind(shape[1])))
	add_child(tools)
	_pen = BFEditorUI.button("✎ Pen", Callable(), "Draw lines with the mouse")
	_pen.toggle_mode = true
	var pen_picker: ColorPickerButton = ColorPickerButton.new()
	pen_picker.color = pen_color
	pen_picker.custom_minimum_size = Vector2(32.0, 24.0) * BFEditorUI.scale()
	pen_picker.color_changed.connect(func(color: Color) -> void: pen_color = color)
	var width: HSlider = HSlider.new()
	width.min_value = 0.005
	width.max_value = 0.12
	width.step = 0.005
	width.value = pen_width
	width.custom_minimum_size.x = 80.0 * BFEditorUI.scale()
	width.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	width.value_changed.connect(func(value: float) -> void: pen_width = value)
	_pen_mirror.text = "Mirror"
	_pen_mirror.tooltip_text = "New shapes and lines appear on both sides"
	add_child(BFEditorUI.row([_pen, pen_picker, width, _pen_mirror]))
	_canvas.custom_minimum_size = Vector2.ONE * 280.0 * BFEditorUI.scale()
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


func edit(new_art: BFPrintArt, color: Color, texture_below: Texture2D) -> void:
	art = new_art if new_art != null else BFPrintArt.new()
	background = color
	below = texture_below
	selected = mini(selected, art.layers.size() - 1)
	_refresh()


func select(index: int) -> void:
	selected = index
	_refresh()


func _refresh() -> void:
	_layers.clear()
	# The top layer comes first, like in other paint programs.
	for index: int in range(art.layers.size() - 1, -1, -1):
		var layer: BFPrintLayer = art.layers[index]
		_layers.add_item(layer.text if layer.shape == "text" and not layer.text.is_empty() else (layer.pattern if layer.shape == "pattern" else layer.shape).capitalize())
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
	var hidden: Array[StringName] = [&"shape", &"lines"]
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
	layer.mirror = _pen_mirror.button_pressed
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
	_canvas.draw_rect(Rect2(Vector2.ZERO, size), background)
	if below != null:
		_canvas.draw_texture_rect(below, Rect2(Vector2.ZERO, size), false)
	var shown: BFPrintArt = _drag_art if _drag_art != null else art
	var texture: Texture2D = shown.get_texture()
	if texture != null:
		_canvas.draw_texture_rect(texture, Rect2(Vector2.ZERO, size), false)
	_canvas.draw_dashed_line(Vector2(size.x * 0.5, 0.0), Vector2(size.x * 0.5, size.y), Color(1.0, 1.0, 1.0, 0.35))
	if _stroke != null:
		for line: PackedVector2Array in _stroke.lines:
			if line.size() > 1:
				var points: PackedVector2Array = PackedVector2Array()
				for point: Vector2 in line:
					points.append(point * size)
				_canvas.draw_polyline(points, _stroke.outline, _stroke.outline_width * size.x, true)
	if selected >= 0 and selected < shown.layers.size() and _stroke == null:
		var box: Rect2 = shown.layers[selected].get_rect()
		_canvas.draw_rect(Rect2(box.position * size, box.size * size), Color.WHITE, false, 1.5)
		if shown.layers[selected].shape != "drawing":
			_canvas.draw_rect(Rect2(box.end * size - Vector2.ONE * 5.0, Vector2.ONE * 10.0), Color.WHITE)


func _on_canvas_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var click: InputEventMouseButton = event
		if click.button_index != MOUSE_BUTTON_LEFT:
			return
		var point: Vector2 = click.position / _canvas.size
		if click.pressed:
			_canvas.grab_focus()
			press(point)
		else:
			release()
		_canvas.accept_event()
	elif event is InputEventMouseMotion:
		drag((event as InputEventMouseMotion).position / _canvas.size)
	elif event is InputEventKey and event.is_pressed() and (event as InputEventKey).keycode == KEY_DELETE:
		delete_layer()
		_canvas.accept_event()


## Points go from 0 to 1.
func press(point: Vector2) -> void:
	if _pen.button_pressed:
		_stroke = BFPrintLayer.new()
		_stroke.shape = "drawing"
		_stroke.outline = pen_color
		_stroke.outline_width = pen_width
		_stroke.mirror = _pen_mirror.button_pressed
		_stroke.lines = [PackedVector2Array([point])]
		return
	if selected >= 0 and art.layers[selected].shape != "drawing" and art.layers[selected].get_rect().end.distance_to(point) < 0.05:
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
		if line[-1].distance_to(point) > 0.008:
			line.append(point.clampf(0.0, 1.0))
			_stroke.lines = [line] as Array[PackedVector2Array]
			_canvas.queue_redraw()
	elif _drag_from != Vector2.INF and selected >= 0:
		_drag_art = BFPrintArt.new()
		_drag_art.layers = _copy_layers()
		var layer: BFPrintLayer = _drag_art.layers[selected]
		if _drag_corner:
			layer.size = ((point - layer.position) * 2.0).abs().clampf(0.03, 2.0)
		else:
			layer.move(point - _drag_from)
			# Snap to the middle.
			if layer.shape != "drawing" and absf(layer.position.x - 0.5) < 0.02:
				layer.position.x = 0.5
		_canvas.queue_redraw()


func release() -> void:
	if _stroke != null:
		var finished: BFPrintLayer = _stroke
		_stroke = null
		# Lines with the same pen join the drawing below them.
		if selected >= 0 and art.layers[selected].shape == "drawing" and art.layers[selected].outline == finished.outline and is_equal_approx(art.layers[selected].outline_width, finished.outline_width) and art.layers[selected].mirror == finished.mirror:
			var lines: Array[PackedVector2Array] = art.layers[selected].lines.duplicate()
			lines.append_array(finished.lines)
			set_layer_value(&"lines", lines)
		else:
			add_layer(finished)
	elif _drag_art != null:
		var layers: Array[BFPrintLayer] = _drag_art.layers
		_drag_art = null
		_store(layers, selected)
	_drag_from = Vector2.INF


func set_pen(on: bool) -> void:
	_pen.button_pressed = on
