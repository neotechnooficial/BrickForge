@tool
class_name BFWidgetCanvas
extends Control
## Shows real widgets with example data. Click, move and resize them.

signal selected(widget: BFWidgetData)
## Sent once after a widget was moved or resized with the mouse or the arrow keys.
signal placed(widget: BFWidgetData, offset: Vector2, extent: Vector2)
signal delete_pressed
signal duplicate_pressed

const ASPECTS: Dictionary[String, float] = {"16:9": 16.0 / 9.0, "16:10": 1.6, "21:9": 21.0 / 9.0, "4:3": 4.0 / 3.0, "Split 8:9": 8.0 / 9.0}
const HANDLE: float = 7.0

var aspect: String = "16:9"
var snap: float = 4.0
var show_safe_area: bool = false
var background: Color = Color("5f7f8f")
var is_editable: bool = true
## The widget being edited, or null.
var current: BFWidgetData
var margin: float = 0.0
var widget_scale: float = 1.0

var _root: Control = Control.new()
var _shade: ColorRect = ColorRect.new()
var _overlay: Control = Control.new()
var _widgets: Dictionary[BFWidgetData, BFWidget] = {}
var _parents: Dictionary[BFWidgetData, BFWidgetData] = {}
var _drag_start: Vector2
var _drag_offset: Vector2
var _drag_size: Vector2
## -1 nothing, 0 moving, 1 resizing.
var _drag_mode: int = -1


func _ready() -> void:
	clip_contents = true
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	custom_minimum_size = Vector2(320.0, 200.0)
	_root.clip_contents = true
	add_child(_root)
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.focus_mode = Control.FOCUS_CLICK
	_overlay.gui_input.connect(_on_input)
	_overlay.draw.connect(_draw_overlay)
	add_child(_overlay)


## [param shade] is the background color of a menu screen, or transparent.
func show_widgets(list: Array[BFWidgetData], look: BFHudTheme, shade: Color = Color.TRANSPARENT) -> void:
	for child: Node in _root.get_children():
		_root.remove_child(child)
		if child != _shade:
			child.queue_free()
	_widgets.clear()
	_parents.clear()
	_shade.color = shade
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_shade)
	_root.theme = look.make_theme()
	for data: BFWidgetData in list:
		var widget: BFWidget = BFWidget.create(data, 0, look)
		if widget != null:
			_root.add_child(widget)
			_remember(widget, null)
	_arrange()
	_overlay.queue_redraw()


func _remember(widget: BFWidget, parent: BFWidgetData) -> void:
	_widgets[widget.data] = widget
	_parents[widget.data] = parent
	for child: Node in widget.get_children():
		if child is BFWidget:
			_remember(child as BFWidget, widget.data)


func get_widget(data: BFWidgetData) -> BFWidget:
	return _widgets.get(data)


func get_design_size() -> Vector2:
	return Vector2(BFHud.DESIGN_SIZE.y * ASPECTS[aspect], BFHud.DESIGN_SIZE.y)


func _process(_delta: float) -> void:
	_arrange()
	_overlay.queue_redraw()


func _arrange() -> void:
	var design: Vector2 = get_design_size()
	var factor: float = minf(size.x / design.x, size.y / design.y) * 0.96
	_root.scale = Vector2.ONE * factor
	_root.size = design
	_root.position = (size - design * factor) * 0.5
	_shade.size = design
	for child: Node in _root.get_children():
		if child is BFWidget:
			var widget: BFWidget = child
			widget.place((design - Vector2.ONE * margin * 2.0) / widget_scale)
			widget.scale = Vector2.ONE * widget_scale
			widget.pivot_offset = Vector2.ZERO
			widget.position = widget.position * widget_scale + Vector2.ONE * margin


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.1, 0.1, 0.12))
	draw_rect(Rect2(_root.position, _root.size * _root.scale), background)


## Rectangle of a widget inside this control.
func get_rect_of(data: BFWidgetData) -> Rect2:
	var widget: BFWidget = _widgets.get(data)
	if widget == null:
		return Rect2()
	var place: Transform2D = get_global_transform().affine_inverse() * widget.get_global_transform()
	return Rect2(place.origin, widget.size * place.get_scale())


func _draw_overlay() -> void:
	queue_redraw()
	if show_safe_area:
		var area: Rect2 = Rect2(_root.position, _root.size * _root.scale)
		_overlay.draw_rect(area.grow_individual(-area.size.x * 0.05, -area.size.y * 0.05, -area.size.x * 0.05, -area.size.y * 0.05), Color(1.0, 0.8, 0.2, 0.8), false, 1.0)
	if current == null or not _widgets.has(current):
		return
	var box: Rect2 = get_rect_of(current)
	_overlay.draw_rect(box, Color("4db8ff"), false, 2.0)
	if is_editable:
		_overlay.draw_rect(Rect2(box.end - Vector2.ONE * HANDLE, Vector2.ONE * HANDLE * 2.0), Color.WHITE)
		_overlay.draw_rect(Rect2(box.end - Vector2.ONE * HANDLE, Vector2.ONE * HANDLE * 2.0), Color("1769aa"), false, 2.0)


## Children lie above their parents, later widgets above earlier ones.
func find_at(point: Vector2) -> BFWidgetData:
	var found: BFWidgetData = null
	for data: BFWidgetData in _widgets:
		if get_rect_of(data).has_point(point):
			found = data
	return found


func _on_input(event: InputEvent) -> void:
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button != null and button.button_index == MOUSE_BUTTON_LEFT:
		if button.pressed:
			_press(button.position)
		elif _drag_mode >= 0:
			_release()
		_overlay.accept_event()
		return
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null and _drag_mode >= 0:
		drag_to(motion.position)
		return
	var key: InputEventKey = event as InputEventKey
	if key != null and key.pressed and current != null and is_editable:
		_on_key(key)


func _press(point: Vector2) -> void:
	_drag_mode = -1
	var box: Rect2 = get_rect_of(current) if current != null else Rect2()
	if is_editable and current != null and Rect2(box.end - Vector2.ONE * HANDLE * 1.5, Vector2.ONE * HANDLE * 3.0).has_point(point):
		_drag_mode = 1
	else:
		var hit: BFWidgetData = find_at(point)
		if hit != current:
			current = hit
			selected.emit(hit)
		_drag_mode = 0 if hit != null and is_editable else -1
	if current != null:
		_drag_start = point
		_drag_offset = current.offset
		_drag_size = current.size


func drag_to(point: Vector2) -> void:
	var step: Vector2 = (point - _drag_start) / (_root.scale.x * widget_scale)
	if _drag_mode == 0:
		current.offset = (_drag_offset + step * get_direction(current)).snapped(Vector2.ONE * snap)
	elif _drag_mode == 1:
		var grow: Vector2 = step
		# Centered widgets grow to both sides.
		if current.anchor != BFWidgetData.Anchor.FULL and current.anchor % 3 == 1:
			grow.x *= 2.0
		current.size = (_drag_size + grow).snapped(Vector2.ONE * snap).max(Vector2.ONE * 8.0)


## Positive offsets point into the screen, so they are turned around at the right and bottom edge.
static func get_direction(data: BFWidgetData) -> Vector2:
	if data.anchor == BFWidgetData.Anchor.FULL:
		return Vector2.ONE
	@warning_ignore("integer_division")
	return Vector2(-1.0 if data.anchor % 3 == 2 else 1.0, -1.0 if data.anchor / 3 == 2 else 1.0)


func _release() -> void:
	_drag_mode = -1
	_send(_drag_offset, _drag_size)


## Puts the old values back first, so the page can make one undo step.
func _send(old_offset: Vector2, old_size: Vector2) -> void:
	var offset: Vector2 = current.offset
	var extent: Vector2 = current.size
	if offset == old_offset and extent == old_size:
		return
	current.offset = old_offset
	current.size = old_size
	placed.emit(current, offset, extent)


func _on_key(key: InputEventKey) -> void:
	var steps: Dictionary[Key, Vector2] = {KEY_LEFT: Vector2.LEFT, KEY_RIGHT: Vector2.RIGHT, KEY_UP: Vector2.UP, KEY_DOWN: Vector2.DOWN}
	if steps.has(key.keycode):
		var before: Vector2 = current.offset
		current.offset += steps[key.keycode] * get_direction(current) * (snap * 4.0 if key.shift_pressed else 1.0)
		_send(before, current.size)
	elif key.keycode == KEY_DELETE:
		delete_pressed.emit()
	elif key.keycode == KEY_D and key.is_command_or_control_pressed():
		duplicate_pressed.emit()
	else:
		return
	_overlay.accept_event()
