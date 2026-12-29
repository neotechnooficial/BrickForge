@tool
class_name BFPaintSurface
extends RefCounted
## The surface of a model, split into sides that can be painted.
## A place on a side is given in units: (0, 0) is the upper left corner of the picture and (1, 1) the lower right one.

## The paint lies this far above the model, in meters.
const LIFT: float = 0.0015
const UNIT: Rect2 = Rect2(0.0, 0.0, 1.0, 1.0)
const SIDES: Array[StringName] = [&"front", &"back", &"left", &"right", &"top", &"bottom", &"around"]
const PIXELS_PER_METER: float = 260.0

## [right, down, out] seen from outside. The model looks along +Z, so its left side is +X.
const AXES: Dictionary[StringName, Array] = {
	&"front": [Vector3.RIGHT, Vector3.DOWN, Vector3.BACK], &"back": [Vector3.LEFT, Vector3.DOWN, Vector3.FORWARD],
	&"left": [Vector3.FORWARD, Vector3.DOWN, Vector3.RIGHT], &"right": [Vector3.BACK, Vector3.DOWN, Vector3.LEFT],
	&"top": [Vector3.RIGHT, Vector3.BACK, Vector3.UP], &"bottom": [Vector3.RIGHT, Vector3.FORWARD, Vector3.DOWN],
}

class PaintSide:
	extends RefCounted
	var id: StringName
	## Meters per unit.
	var size: Vector2 = Vector2.ONE
	## Everything that can be painted, in units.
	var area: Rect2 = UNIT
	var pixels: int = 256
	## Units for one turn around the model, 0 for flat sides.
	var wrap: float = 0.0
	var faces: PackedInt32Array = PackedInt32Array()
	var _origin: Vector3
	var _right: Vector3
	var _down: Vector3

	func to_unit(point: Vector3) -> Vector2:
		var offset: Vector3 = point - _origin
		if wrap > 0.0:
			return Vector2(atan2(offset.x, offset.z) / TAU * wrap + 0.5, -offset.y / size.y)
		return Vector2(offset.dot(_right) / size.x, offset.dot(_down) / size.y)

	func copy_place(other: PaintSide) -> void:
		size = other.size
		area = other.area
		pixels = other.pixels
		wrap = other.wrap
		_origin = other._origin
		_right = other._right
		_down = other._down

	## Width of a brush in units.
	func to_width(meters: float) -> float:
		return meters / sqrt(size.x * size.y)


class Hit:
	extends RefCounted
	var side: PaintSide
	var unit: Vector2
	var point: Vector3
	var normal: Vector3
	var distance: float


var sides: Dictionary[StringName, PaintSide] = {}

var _points: PackedVector3Array = PackedVector3Array()
var _normals: PackedVector3Array = PackedVector3Array()
var _side_of_face: Array[PaintSide] = []
var _solid: TriangleMesh = TriangleMesh.new()
var _meshes: Dictionary[StringName, ArrayMesh] = {}

## Places of studs, to find their walls: cell -> list of transforms.
var _studs: Dictionary[Vector3i, Array] = {}

static var _for_parts: Dictionary[String, BFPaintSurface] = {}
static var _for_baked: Dictionary[String, BFPaintSurface] = {}


## The sides of a brick. The walls of studs belong to the side that the stud stands on.
static func for_part(part: BFPart) -> BFPaintSurface:
	if not _for_parts.has(part.id):
		_for_parts[part.id] = make([[part.mesh, Transform3D.IDENTITY]], {}, 0.0, part.studs)
	return _for_parts[part.id]


## The same sides on the simpler model that [BFBrickBaker] uses.
static func for_baked(part: BFPart, stud: Mesh) -> BFPaintSurface:
	if not _for_baked.has(part.id):
		var pieces: Array = [[part.far_mesh, Transform3D.IDENTITY]]
		for place: Transform3D in part.studs:
			pieces.append([stud, place])
		var result: BFPaintSurface = make(pieces, {}, 0.0, part.studs)
		var exact: BFPaintSurface = for_part(part)
		for id: StringName in result.sides.keys():
			if exact.sides.has(id):
				result.sides[id].copy_place(exact.sides[id])
			else:
				result.sides.erase(id)
		_for_baked[part.id] = result
	return _for_baked[part.id]


## [param pieces] are [mesh, transform]. [param frames] places the unit square of a side: left, top, width and height in meters.
## With [param arc] the model is round: the side "around" replaces the four walls, and one unit covers this angle.
static func make(pieces: Array, frames: Dictionary[StringName, Rect2] = {}, arc: float = 0.0, studs: Array[Transform3D] = []) -> BFPaintSurface:
	var result: BFPaintSurface = BFPaintSurface.new()
	for piece: Array in pieces:
		result._add_mesh(piece[0] as Mesh, piece[1] as Transform3D)
	for stud: Transform3D in studs:
		var cell: Vector3i = Vector3i((stud.origin / BF.STUD).floor())
		if not result._studs.has(cell):
			result._studs[cell] = []
		result._studs[cell].append(stud)
	if not result._points.is_empty():
		result._solid.create_from_faces(result._points)
	result._split(arc > 0.0)
	for id: StringName in result.sides:
		result._place(result.sides[id], frames, arc)
	return result


func _add_mesh(mesh: Mesh, place: Transform3D) -> void:
	if mesh == null:
		return
	var turn: Basis = place.basis.inverse().transposed()
	for surface: int in mesh.get_surface_count():
		var arrays: Array = mesh.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var corners: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(points.size()))
		for corner: int in corners:
			_points.append(place * points[corner])
			_normals.append((turn * normals[corner]).normalized())


func _split(is_round: bool) -> void:
	@warning_ignore("integer_division")
	for face: int in _points.size() / 3:
		var at: int = face * 3
		var out: Vector3 = (_points[at + 2] - _points[at]).cross(_points[at + 1] - _points[at]).normalized()
		var id: StringName = _name_direction(out)
		if is_round:
			id = &"around" if absf(out.y) < 0.75 else (&"top" if out.y > 0.0 else &"bottom")
		elif not out.is_zero_approx():
			var middle: Vector3 = (_points[at] + _points[at + 1] + _points[at + 2]) / 3.0
			var stud_side: StringName = _find_stud(middle)
			id = stud_side if not stud_side.is_empty() else _find_open_side(middle, out, id)
		if not sides.has(id):
			sides[id] = PaintSide.new()
			sides[id].id = id
		sides[id].faces.append(face)
		_side_of_face.append(sides[id])


static func _name_direction(out: Vector3) -> StringName:
	var axis: int = out.abs().max_axis_index()
	return [&"left", &"top", &"front"][axis] if out[axis] >= 0.0 else [&"right", &"bottom", &"back"][axis]


## The side a stud stands on, when the point belongs to a stud.
func _find_stud(point: Vector3) -> StringName:
	if _studs.is_empty():
		return &""
	var cell: Vector3i = Vector3i((point / BF.STUD).floor())
	for x: int in range(-1, 2):
		for y: int in range(-1, 2):
			for z: int in range(-1, 2):
				for stud: Transform3D in _studs.get(cell + Vector3i(x, y, z), []):
					var local: Vector3 = stud.affine_inverse() * point
					if local.y > 0.004 and local.y < 0.1 and Vector2(local.x, local.z).length() < 0.13:
						return _name_direction(stud.basis.y)
	return &""


## Walls of holes cannot be seen from their own direction. They join the side from which the hole is open.
## Otherwise paint in a hole would also show on the outside.
func _find_open_side(point: Vector3, out: Vector3, id: StringName) -> StringName:
	var start: Vector3 = point + out * 0.002
	if _is_open(start, AXES[id][2] as Vector3):
		return id
	var best: StringName = id
	var best_match: float = -0.3
	for other: StringName in AXES:
		var direction: Vector3 = AXES[other][2]
		if out.dot(direction) > best_match and _is_open(start, direction):
			best = other
			best_match = out.dot(direction)
	return best


func _is_open(start: Vector3, direction: Vector3) -> bool:
	return _solid.intersect_ray(start, direction).is_empty()


func _place(side: PaintSide, frames: Dictionary[StringName, Rect2], arc: float) -> void:
	if side.id == &"around":
		var frame: Rect2 = frames[&"around"]
		side.wrap = TAU / arc
		side.size = Vector2(frame.size.x, frame.size.y)
		side._origin = Vector3(0.0, frame.position.y, frame.position.x)
	else:
		side._right = AXES[side.id][0]
		side._down = AXES[side.id][1]
		if frames.has(side.id):
			side.size = frames[side.id].size
			side._origin = side._right * frames[side.id].position.x + Vector3.UP * frames[side.id].position.y
	var box: Rect2 = _measure(side)
	if side.wrap > 0.0:
		box = Rect2(0.5 - side.wrap * 0.5, box.position.y, side.wrap, box.size.y)
	elif not frames.has(side.id):
		# The picture is as large as the longer edge, so circles stay round.
		var extent: float = maxf(maxf(box.size.x, box.size.y), 0.01)
		side.size = Vector2.ONE * extent
		side._origin = (side._right * (box.get_center().x - extent * 0.5)) + side._down * (box.get_center().y - extent * 0.5)
		box = _measure(side)
	side.area = box.grow_individual(0.0 if side.wrap > 0.0 else 0.01, 0.01, 0.0 if side.wrap > 0.0 else 0.01, 0.01)
	side.pixels = clampi(int(maxf(side.size.x, side.size.y) * PIXELS_PER_METER), 128, 1024)
	if frames.has(side.id):
		side.pixels = 256


func _measure(side: PaintSide) -> Rect2:
	var box: Rect2 = Rect2(side.to_unit(_points[side.faces[0] * 3]), Vector2.ZERO)
	for face: int in side.faces:
		for corner: int in 3:
			box = box.expand(side.to_unit(_points[face * 3 + corner]))
	return box


## Units of the corners of a face. Faces on the seam of a round model are not torn apart.
func _get_units(side: PaintSide, face: int) -> PackedVector2Array:
	var result: PackedVector2Array = PackedVector2Array()
	for corner: int in 3:
		var unit: Vector2 = side.to_unit(_points[face * 3 + corner])
		if side.wrap > 0.0 and corner > 0:
			unit.x = result[0].x + wrapf(unit.x - result[0].x, -side.wrap * 0.5, side.wrap * 0.5)
		result.append(unit)
	return result


## The faces of one side. UV holds the units.
func get_mesh(id: StringName) -> ArrayMesh:
	if not _meshes.has(id):
		_meshes[id] = ArrayMesh.new()
		_meshes[id].add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, get_arrays(id))
	return _meshes[id]


func get_arrays(id: StringName) -> Array:
	var points: PackedVector3Array = PackedVector3Array()
	var normals: PackedVector3Array = PackedVector3Array()
	var units: PackedVector2Array = PackedVector2Array()
	for face: int in sides[id].faces:
		units.append_array(_get_units(sides[id], face))
		for corner: int in range(face * 3, face * 3 + 3):
			points.append(_points[corner] + _normals[corner] * LIFT)
			normals.append(_normals[corner])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = units
	return arrays


## The outline of a side as a flat mesh in units, for the painter.
func get_flat_mesh(id: StringName) -> ArrayMesh:
	var points: PackedVector3Array = PackedVector3Array()
	for face: int in sides[id].faces:
		for unit: Vector2 in _get_units(sides[id], face):
			points.append(Vector3(unit.x, unit.y, 0.0))
	if sides[id].wrap > 0.0:
		# Faces on the seam stick out on one side and are missing on the other.
		for point: Vector3 in points.duplicate():
			points.append(point - Vector3.RIGHT * sides[id].wrap)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## First place on a ray, or null.
func cast(origin: Vector3, direction: Vector3) -> Hit:
	if _points.is_empty():
		return null
	var found: Dictionary = _solid.intersect_ray(origin, direction.normalized())
	if found.is_empty():
		return null
	var hit: Hit = Hit.new()
	hit.point = found["position"]
	hit.normal = (found["normal"] as Vector3).normalized()
	if hit.normal.dot(direction) > 0.0:
		hit.normal = -hit.normal
	hit.side = _side_of_face[found["face_index"] as int]
	hit.unit = hit.side.to_unit(hit.point)
	hit.distance = origin.distance_to(hit.point)
	return hit


## All sides that a round brush touches: [side, unit, lane]. Lanes are copies next to the seam of a round model.
func find_touched(hit: Hit, radius: float) -> Array[Array]:
	var touched: Dictionary[PaintSide, bool] = {hit.side: true}
	var across: Vector3 = hit.normal.cross(Vector3.UP if absf(hit.normal.y) < 0.9 else Vector3.RIGHT).normalized()
	for step: int in 8:
		var outward: Vector3 = across.rotated(hit.normal, TAU * step / 8.0)
		# Once from above, and once from beside for the faces behind an edge.
		for ray: Array in [[hit.point + outward * radius + hit.normal * radius, -hit.normal], [hit.point + outward * radius * 1.01 - hit.normal * radius * 0.5, -outward]]:
			var other: Hit = cast(ray[0] as Vector3, ray[1] as Vector3)
			if other != null and other.point.distance_to(hit.point) < radius * 1.2 and other.normal.dot(hit.normal) > -0.2:
				touched[other.side] = true
	var result: Array[Array] = []
	for side: PaintSide in touched:
		var unit: Vector2 = side.to_unit(hit.point)
		result.append([side, unit, 0])
		var width: float = side.to_width(radius)
		if side.wrap > 0.0 and unit.x - width < side.area.position.x:
			result.append([side, unit + Vector2(side.wrap, 0.0), 1])
		elif side.wrap > 0.0 and unit.x + width > side.area.end.x:
			result.append([side, unit - Vector2(side.wrap, 0.0), 2])
	return result


## Later pictures are drawn over earlier ones: use a higher [param order].
static func make_material(texture: Texture2D, area: Rect2, wraps: bool, order: int) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = preload("res://addons/brickforge/bricks/brick_paint.gdshader")
	material.set_shader_parameter(&"art", texture)
	material.set_shader_parameter(&"area", Vector4(area.position.x, area.position.y, area.size.x, area.size.y))
	material.set_shader_parameter(&"wraps", wraps)
	material.render_priority = order
	return material
