@tool
class_name BFTerrainTool
extends Node
## Paints the heights of a terrain object.

enum Brush { RAISE, LOWER, FLATTEN, SMOOTH }

var objects: BFObjectTool
var is_active: bool = false
var brush: Brush = Brush.RAISE
## In cells.
var radius: int = 2

var _object: BFObjectData
var _heights: PackedInt32Array = PackedInt32Array()
var _before: Variant = null
var _flat_height: int = 0
var _last_cell: Vector2i = Vector2i(-999, -999)


func setup(object_tool: BFObjectTool) -> void:
	objects = object_tool
	objects.view.tool_input.connect(_on_input)


## The first terrain of the level, or null.
func find_terrain() -> BFObjectData:
	for object: BFObjectData in objects.level.objects:
		if object.type == &"core.terrain":
			return object
	return null


func create_terrain(columns: int, rows: int) -> void:
	var data: BFObjectData = BFObjectData.make(&"core.terrain", objects.level.make_name("terrain"), Vector3.ZERO, {&"columns": columns, &"rows": rows})
	var heights: PackedInt32Array = PackedInt32Array()
	heights.resize(columns * rows)
	data.properties[&"heights"] = heights
	objects.add([data] as Array[BFObjectData], "Create terrain")


func _value(name: StringName) -> Variant:
	return _object.properties.get(name, BF.api.objects.get_type(_object.type).get_default(name))


func _on_input(event: InputEvent) -> void:
	if not is_active:
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		if (event as InputEventMouseButton).pressed:
			_begin((event as InputEventMouseButton).position)
		else:
			_finish()
	elif event is InputEventMouseMotion and _before != null:
		_paint((event as InputEventMouseMotion).position)


func _begin(point: Vector2) -> void:
	_object = find_terrain()
	if _object == null:
		return
	_heights = (_value(&"heights") as PackedInt32Array).duplicate()
	_heights.resize(int(_value(&"columns")) * int(_value(&"rows")))
	_before = _object.properties.duplicate()
	_last_cell = Vector2i(-999, -999)
	var cell: Vector2i = get_cell(point)
	_flat_height = _heights[cell.y * int(_value(&"columns")) + cell.x] if _is_inside(cell) else 0
	_paint(point)


func _is_inside(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < int(_value(&"columns")) and cell.y < int(_value(&"rows"))


## Cell below the mouse, found by walking along the ray.
func get_cell(point: Vector2) -> Vector2i:
	var ray: Array[Vector3] = objects.view.get_ray(point)
	var back: Transform3D = _object.transform.affine_inverse()
	var size: float = _value(&"cell")
	var columns: int = _value(&"columns")
	var rows: int = _value(&"rows")
	var travelled: float = 0.0
	while travelled < 200.0:
		var here: Vector3 = back * (ray[0] + ray[1] * travelled)
		var cell: Vector2i = Vector2i(floori(here.x / size + columns * 0.5), floori(here.z / size + rows * 0.5))
		if _is_inside(cell) and here.y <= _heights[cell.y * columns + cell.x] * BF.PLATE:
			return cell
		travelled += 0.15
	return Vector2i(-1, -1)


func _paint(point: Vector2) -> void:
	var cell: Vector2i = get_cell(point)
	if not _is_inside(cell) or cell == _last_cell:
		return
	_last_cell = cell
	apply_brush(cell)
	_object.properties[&"heights"] = _heights.duplicate()
	objects._show(_object)


## Changes the heights around a cell. Separate from the mouse so tests can use it.
func apply_brush(cell: Vector2i) -> void:
	var columns: int = _value(&"columns")
	var source: PackedInt32Array = _heights.duplicate()
	for x: int in range(-radius, radius + 1):
		for z: int in range(-radius, radius + 1):
			var at: Vector2i = cell + Vector2i(x, z)
			if x * x + z * z > radius * radius or not _is_inside(at):
				continue
			var index: int = at.y * columns + at.x
			match brush:
				Brush.RAISE:
					_heights[index] += 1
				Brush.LOWER:
					_heights[index] = maxi(_heights[index] - 1, -20)
				Brush.FLATTEN:
					_heights[index] = _flat_height
				Brush.SMOOTH:
					var sum: int = 0
					var count: int = 0
					for near: Vector2i in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN] as Array[Vector2i]:
						if _is_inside(at + near):
							sum += source[(at.y + near.y) * columns + at.x + near.x]
							count += 1
					_heights[index] = roundi(float(sum) / count)


func _finish() -> void:
	if _before == null:
		return
	var after: Dictionary = _object.properties.duplicate()
	var before: Dictionary = _before
	_before = null
	if before.get(&"heights") != after.get(&"heights"):
		objects.history.commit("Paint terrain", objects._apply_properties.bind([_object] as Array[BFObjectData], [after] as Array[Dictionary]), objects._apply_properties.bind([_object] as Array[BFObjectData], [before] as Array[Dictionary]))
