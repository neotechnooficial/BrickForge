@tool
class_name BFBrickPicker
extends RefCounted
## Finds the brick below the mouse and free places next to other bricks.

const CELL: float = 2.4
const MAX_DISTANCE: float = 160.0

class Hit:
	extends RefCounted
	## -1 is the ground.
	var brick: int = -1
	var point: Vector3
	var normal: Vector3 = Vector3.UP
	var distance: float = INF


var bricks: BFBrickSet
var _cells: Dictionary[Vector3i, PackedInt32Array] = {}
var _is_dirty: bool = true


func _init(brick_set: BFBrickSet) -> void:
	bricks = brick_set


func mark_dirty() -> void:
	_is_dirty = true


func _update() -> void:
	if not _is_dirty:
		return
	_is_dirty = false
	_cells.clear()
	for index: int in bricks.size():
		var box: AABB = bricks.get_brick_aabb(index)
		_each_cell(box, func(cell: Vector3i) -> void:
			if not _cells.has(cell):
				_cells[cell] = PackedInt32Array()
			_cells[cell].append(index))


static func _each_cell(box: AABB, action: Callable) -> void:
	var first: Vector3i = Vector3i((box.position / CELL).floor())
	var last: Vector3i = Vector3i((box.end / CELL).floor())
	for x: int in range(first.x, last.x + 1):
		for y: int in range(first.y, last.y + 1):
			for z: int in range(first.z, last.z + 1):
				action.call(Vector3i(x, y, z))


## Closest brick on a ray, or null.
func cast(origin: Vector3, direction: Vector3) -> Hit:
	_update()
	if _cells.is_empty():
		return null
	var best: Hit = Hit.new()
	var tested: Dictionary[int, bool] = {}
	var travelled: float = 0.0
	while travelled < MAX_DISTANCE and travelled < best.distance + CELL * 2.0:
		var cell: Vector3i = Vector3i(((origin + direction * travelled) / CELL).floor())
		travelled += CELL * 0.35
		for index: int in _cells.get(cell, PackedInt32Array()):
			if not tested.has(index):
				tested[index] = true
				_test(index, origin, direction, best)
	return best if best.brick >= 0 else null


func _test(index: int, origin: Vector3, direction: Vector3, best: Hit) -> void:
	var part: BFPart = bricks.get_part(index)
	if part == null:
		return
	var place: Transform3D = bricks.get_transform(index)
	var back: Transform3D = place.affine_inverse()
	var local: Variant = part.body.intersects_ray(back * origin, back.basis * direction)
	if local == null:
		return
	var point: Vector3 = place * (local as Vector3)
	var distance: float = origin.distance_to(point)
	if distance >= best.distance or (point - origin).dot(direction) < 0.0:
		return
	best.brick = index
	best.distance = distance
	best.point = point
	best.normal = (place.basis * _face_normal(part.body, local as Vector3)).normalized()


static func _face_normal(box: AABB, point: Vector3) -> Vector3:
	var best: Vector3 = Vector3.UP
	var best_distance: float = INF
	for axis: int in 3:
		for side: int in 2:
			var distance: float = absf(point[axis] - (box.end[axis] if side == 1 else box.position[axis]))
			if distance < best_distance:
				best_distance = distance
				best = Vector3.ZERO
				best[axis] = 1.0 if side == 1 else -1.0
	return best


## Bricks that touch a box, ignoring bricks that only share a face.
func find_overlaps(box: AABB) -> PackedInt32Array:
	_update()
	var inside: AABB = box.grow(-0.02)
	var found: Dictionary[int, bool] = {}
	_each_cell(box, func(cell: Vector3i) -> void:
		for index: int in _cells.get(cell, PackedInt32Array()):
			if not found.has(index) and bricks.get_brick_aabb(index).intersects(inside):
				found[index] = true)
	return PackedInt32Array(found.keys())
