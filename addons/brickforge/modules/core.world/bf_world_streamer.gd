@tool
class_name BFWorldStreamer
extends Node
## Creates the parts of a world that are near players, and removes them when everybody is far away.

const CELL: float = 24.0
## Things disappear a bit later than they appear, so nothing flickers at the border.
const EXTRA: float = 16.0
const MILLISECONDS_PER_FRAME: float = 3.0
## Always there. Studs stay in their field; the rest is needed by menus, quests or the solver.
const KEPT_TYPES: Array[StringName] = [&"core.start", &"core.stud_trail", &"core.level_door", &"core.travel_point", &"core.world_gate", &"core.npc", &"core.race", &"core.race_gate", &"core.terrain", &"core.water", &"core.kill_zone", &"core.summon_pad", &"core.vehicle", &"core.boss", &"core.music_zone"]

var distance: float = 60.0

var _world: BFLevel
var _bricks: BFBrickSet
## Cell -> objects that start there.
var _cells: Dictionary[Vector2i, Array] = {}
## Data -> living node.
var _living: Dictionary[BFObjectData, BFLevelObject] = {}
## Removed for good, for example smashed. They come back when the cell is left.
var _created: Dictionary[BFObjectData, bool] = {}
var _chunks: Dictionary[Vector3i, PackedInt32Array] = {}
var _chunk_nodes: Dictionary[Vector3i, Node3D] = {}
var _shown: Dictionary[Vector2i, bool] = {}
var _queue: Array[BFObjectData] = []


func _init(world: BFLevel, view_distance: float) -> void:
	_world = world
	distance = view_distance


## Objects that must always exist are returned; the others are created later.
func take(data: BFLevelData, always: Dictionary[StringName, bool]) -> Array[BFObjectData]:
	var kept: Array[BFObjectData] = []
	for object: BFObjectData in data.objects:
		if object.type in KEPT_TYPES or always.has(StringName(object.name)) or _get_extent(object) > CELL:
			kept.append(object)
		else:
			(_cells.get_or_add(_cell_of(object.transform.origin), []) as Array).append(object)
	if data.bricks.size() > 0:
		_bricks = data.bricks
		_chunks = BFBrickBaker.get_chunks(_bricks)
	return kept


static func _get_extent(object: BFObjectData) -> float:
	var size: Variant = object.properties.get(&"size", Vector3.ZERO)
	return maxf((size as Vector3).x, (size as Vector3).z) if size is Vector3 else 0.0


static func _cell_of(point: Vector3) -> Vector2i:
	return Vector2i(floori(point.x / CELL), floori(point.z / CELL))


static func _distance_to(point: Vector3, cell: Vector2i) -> float:
	var nearest: Vector2 = Vector2(point.x, point.z).clamp(Vector2(cell) * CELL, Vector2(cell + Vector2i.ONE) * CELL)
	return nearest.distance_to(Vector2(point.x, point.z))


func _get_viewers() -> Array[Vector3]:
	var result: Array[Vector3] = []
	for target: Node3D in _world.get_camera_targets():
		result.append(target.global_position)
	return result


func _physics_process(_delta: float) -> void:
	var viewers: Array[Vector3] = _get_viewers()
	if not viewers.is_empty():
		update(viewers, MILLISECONDS_PER_FRAME)


## Creates everything around a place at once, for the start and after fast travel.
func load_around(point: Vector3) -> void:
	update([point] as Array[Vector3], INF)


func update(viewers: Array[Vector3], budget: float) -> void:
	var is_near: Callable = func(cell: Vector2i, limit: float) -> bool:
		return viewers.any(func(point: Vector3) -> bool: return _distance_to(point, cell) <= limit)
	for cell: Vector2i in _cells:
		if not _shown.has(cell) and is_near.call(cell, distance):
			_shown[cell] = true
			_queue.append_array(_cells[cell])
		elif _shown.has(cell) and not is_near.call(cell, distance + EXTRA):
			_shown.erase(cell)
			_unload(cell, viewers)
	var ends: float = Time.get_ticks_usec() + budget * 1000.0
	while not _queue.is_empty() and Time.get_ticks_usec() < ends:
		var object: BFObjectData = _queue.pop_front()
		if not _created.has(object) and _shown.has(_cell_of(object.transform.origin)):
			_created[object] = true
			_living[object] = _world.spawn_object(object)
	_update_bricks(viewers, ends)


func _unload(cell: Vector2i, viewers: Array[Vector3]) -> void:
	for object: BFObjectData in _cells[cell]:
		var node: Variant = _living.get(object)
		if is_instance_valid(node):
			var item: BFLevelObject = node
			# Somebody carried it away or stands next to it.
			if viewers.any(func(point: Vector3) -> bool: return point.distance_to(item.global_position) < distance):
				continue
			item._on_unload()
			item.queue_free()
		_living.erase(object)
		_created.erase(object)


func _update_bricks(viewers: Array[Vector3], ends: float) -> void:
	for chunk: Vector3i in _chunks:
		var middle: Vector3 = (Vector3(chunk) + Vector3.ONE * 0.5) * BFBrickBaker.CHUNK
		var near: float = INF
		for point: Vector3 in viewers:
			near = minf(near, Vector2(point.x - middle.x, point.z - middle.z).length() - BFBrickBaker.CHUNK)
		if _chunk_nodes.has(chunk):
			if near > distance + EXTRA:
				_chunk_nodes[chunk].queue_free()
				_chunk_nodes.erase(chunk)
		elif near <= distance and Time.get_ticks_usec() < ends:
			_chunk_nodes[chunk] = _make_chunk(_chunks[chunk])


func _make_chunk(indices: PackedInt32Array) -> Node3D:
	var node: Node3D = BFBrickBaker.make_node(_bricks, indices)
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = BF.LAYER_WORLD
	body.collision_mask = 0
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = BFBrickBaker.make_static_shape(_bricks, indices)
	body.add_child(shape)
	node.add_child(body)
	_world.add_child(node)
	return node


func get_living_count() -> int:
	return _living.values().filter(func(node: Variant) -> bool: return is_instance_valid(node)).size()


## Everything that others mention by name, found in logic, quests and the properties of objects.
static func find_mentioned(data: BFLevelData, others: Array[Resource] = []) -> Dictionary[StringName, bool]:
	var names: Dictionary[StringName, bool] = {}
	for object: BFObjectData in data.objects:
		_collect(object.properties, names, 0)
	for node: BFLogicNodeData in data.logic.nodes:
		_collect(node.properties, names, 0)
	for resource: Resource in data.objectives:
		_collect(resource, names, 0)
	for resource: Resource in others:
		_collect(resource, names, 0)
	var result: Dictionary[StringName, bool] = {}
	for object: BFObjectData in data.objects:
		for wanted: StringName in names:
			if String(wanted) == object.name or (String(wanted).ends_with("*") and object.name.begins_with(String(wanted).trim_suffix("*"))):
				result[StringName(object.name)] = true
				break
	return result


static func _collect(value: Variant, into: Dictionary[StringName, bool], depth: int) -> void:
	if depth > 5:
		return
	if value is StringName or value is String:
		if str(value).length() < 60:
			into[StringName(str(value))] = true
	elif value is Array or value is PackedStringArray:
		for entry: Variant in value:
			_collect(entry, into, depth + 1)
	elif value is Dictionary:
		for entry: Variant in (value as Dictionary).values():
			_collect(entry, into, depth + 1)
	elif value is Resource and (value as Resource).get_script() != null:
		for property: Dictionary in (value as Resource).get_property_list():
			if int(property["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
				_collect((value as Resource).get(str(property["name"])), into, depth + 1)
