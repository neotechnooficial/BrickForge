@tool
class_name BFWorldMap
extends Control
## The world from above: areas that are loaded together, doors, people, travel points and races. Click to go there.

signal place_chosen(point: Vector3)

const MARKS: Dictionary[StringName, Array] = {
	&"core.start": ["Start", Color("ffffff")], &"core.level_door": ["Door", Color("4db8ff")], &"core.travel_point": ["Travel", Color("f2b705")],
	&"core.npc": ["Person", Color("ff9ecd")], &"core.race": ["Race", Color("ff7a1a")], &"core.shop": ["Shop", Color("7de07d")], &"core.summon_pad": ["Vehicles", Color("b48cff")],
}

var level: BFLevelData
var view_distance: float = 60.0
## Middle of the view of the editor.
var focus: Vector3 = Vector3.ZERO

var _box: Rect2 = Rect2(-32.0, -32.0, 64.0, 64.0)


func _init() -> void:
	custom_minimum_size = Vector2(400.0, 300.0)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clip_contents = true


func show_level(data: BFLevelData, distance: float, middle: Vector3) -> void:
	level = data
	view_distance = distance
	focus = middle
	_box = Rect2(focus.x, focus.z, 0.0, 0.0)
	for object: BFObjectData in level.objects:
		_box = _box.merge(_get_rect(object))
	_box = _box.grow(BFWorldStreamer.CELL * 0.5)
	queue_redraw()


static func _get_rect(object: BFObjectData) -> Rect2:
	var size: Variant = object.properties.get(&"size", Vector3.ZERO)
	var extent: Vector3 = (object.transform.basis * (size as Vector3)).abs() if size is Vector3 else Vector3.ZERO
	return Rect2(object.transform.origin.x - extent.x * 0.5, object.transform.origin.z - extent.z * 0.5, extent.x, extent.z)


func _get_factor() -> float:
	return minf(size.x / _box.size.x, size.y / _box.size.y)


func to_map(point: Vector3) -> Vector2:
	return (Vector2(point.x, point.z) - _box.get_center()) * _get_factor() + size * 0.5


func to_world(point: Vector2) -> Vector3:
	var flat: Vector2 = (point - size * 0.5) / _get_factor() + _box.get_center()
	return Vector3(flat.x, 0.0, flat.y)


## Cell -> number of objects.
func count_cells() -> Dictionary[Vector2i, int]:
	var result: Dictionary[Vector2i, int] = {}
	for object: BFObjectData in level.objects:
		var cell: Vector2i = BFWorldStreamer._cell_of(object.transform.origin)
		result[cell] = result.get(cell, 0) + 1
	return result


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("1c2430"))
	if level == null:
		return
	var factor: float = _get_factor()
	for object: BFObjectData in level.objects:
		if object.type in [&"core.block", &"core.terrain", &"core.water"]:
			var area: Rect2 = _get_rect(object)
			draw_rect(Rect2(to_map(Vector3(area.position.x, 0.0, area.position.y)), area.size * factor), Color(object.properties.get(&"color", Color("4a7ba0")) as Color, 0.7))
	var cells: Dictionary[Vector2i, int] = count_cells()
	for cell: Vector2i in cells:
		var corner: Vector2 = to_map(Vector3(cell.x, 0.0, cell.y) * BFWorldStreamer.CELL)
		var tint: Color = Color("5fd068").lerp(Color("ff5a4a"), clampf((cells[cell] - 40.0) / 160.0, 0.0, 1.0))
		draw_rect(Rect2(corner, Vector2.ONE * BFWorldStreamer.CELL * factor), Color(tint, 0.7), false, 1.0)
		draw_string(get_theme_default_font(), corner + Vector2(4, 14), str(cells[cell]), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(tint, 0.9))
	draw_arc(to_map(focus), view_distance * factor, 0.0, TAU, 48, Color(1.0, 1.0, 1.0, 0.5), 1.5)
	for object: BFObjectData in level.objects:
		if object.type == &"core.race":
			var last: Vector2 = to_map(object.transform.origin)
			for gate_name: Variant in object.properties.get(&"checkpoints", []) as Array:
				var gate: BFObjectData = level.find(str(gate_name))
				if gate != null:
					draw_dashed_line(last, to_map(gate.transform.origin), Color("ff7a1a"), 2.0, 6.0)
					last = to_map(gate.transform.origin)
	for object: BFObjectData in level.objects:
		if MARKS.has(object.type):
			var at: Vector2 = to_map(object.transform.origin)
			draw_circle(at, 6.0, Color.BLACK)
			draw_circle(at, 4.5, MARKS[object.type][1] as Color)
			var text: String = str(object.properties.get(&"title", object.properties.get(&"level_id", object.name)))
			draw_string(get_theme_default_font(), at + Vector2(9, 5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)


func _gui_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT and level != null:
		focus = to_world(click.position)
		queue_redraw()
		if click.double_click:
			place_chosen.emit(focus)
