@tool
class_name BFBrickBaker
extends RefCounted
## Merges bricks into few meshes. Covered studs are left out and a lighter mesh is used far away.

const FAR_DISTANCE: float = 45.0
## Bricks are merged in blocks of this size, so the camera can skip blocks it does not see.
const CHUNK: float = 12.0
const STUD_SIDES: int = 12
const GAP: float = 0.014
## Godot allows 256 surfaces in one mesh.
const MAX_PAINT_SURFACES: int = 200

class Buffer:
	extends RefCounted
	var vertices: PackedVector3Array = PackedVector3Array()
	var normals: PackedVector3Array = PackedVector3Array()
	var colors: PackedColorArray = PackedColorArray()
	var indices: PackedInt32Array = PackedInt32Array()

	func add(arrays: Array, transform: Transform3D, tint: Color, use_own_colors: bool) -> void:
		var offset: int = vertices.size()
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		vertices.append_array(transform * points)
		normals.append_array(Transform3D(transform.basis.orthonormalized(), Vector3.ZERO) * (arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array))
		if use_own_colors:
			colors.append_array(arrays[Mesh.ARRAY_COLOR] as PackedColorArray)
		else:
			var fill: PackedColorArray = PackedColorArray()
			fill.resize(points.size())
			fill.fill(tint)
			colors.append_array(fill)
		var source: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var start: int = indices.size()
		indices.resize(start + source.size())
		for index: int in source.size():
			indices[start + index] = source[index] + offset

	func commit(mesh: ArrayMesh, finish: String) -> void:
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_INDEX] = indices
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(mesh.get_surface_count() - 1, BFBrickColors.get_vertex_material(finish))


static var _arrays: Dictionary[String, Array] = {}
static var _stud: Array = []


## Node with the merged bricks. Origin and axes stay the same as in the set.
static func make_node(bricks: BFBrickSet, indices: PackedInt32Array = PackedInt32Array(), use_far_mesh: bool = true) -> Node3D:
	var root: Node3D = Node3D.new()
	for pair: Array in bake(bricks, indices):
		var near: MeshInstance3D = MeshInstance3D.new()
		near.mesh = pair[0]
		if pair[1] == null:
			near.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(near)
		if use_far_mesh and pair[1] != null:
			near.visibility_range_end = FAR_DISTANCE
			var far: MeshInstance3D = MeshInstance3D.new()
			far.mesh = pair[1]
			far.visibility_range_begin = FAR_DISTANCE
			root.add_child(far)
	return root


## Brick indices per block of [constant CHUNK] meters.
static func get_chunks(bricks: BFBrickSet, indices: PackedInt32Array = PackedInt32Array()) -> Dictionary[Vector3i, PackedInt32Array]:
	if indices.is_empty():
		indices = PackedInt32Array(range(bricks.size()))
	var chunks: Dictionary[Vector3i, PackedInt32Array] = {}
	for index: int in indices:
		var cell: Vector3i = Vector3i((bricks.get_transform(index).origin / CHUNK).floor())
		if not chunks.has(cell):
			chunks[cell] = PackedInt32Array()
		chunks[cell].append(index)
	return chunks


## Returns [near mesh, far mesh] for every chunk. Paint has its own meshes: [mesh, null].
static func bake(bricks: BFBrickSet, indices: PackedInt32Array = PackedInt32Array()) -> Array[Array]:
	if indices.is_empty():
		indices = PackedInt32Array(range(bricks.size()))
	var chunks: Dictionary[Vector3i, PackedInt32Array] = get_chunks(bricks, indices)
	var cover: Dictionary[Vector3i, Array] = _collect_solid_boxes(bricks, indices)
	var result: Array[Array] = []
	for cell: Vector3i in chunks:
		var near: ArrayMesh = _merge(bricks, chunks[cell], cover, true)
		result.append([near, _merge(bricks, chunks[cell], cover, false)])
		result.append_array(_merge_paint(bricks, chunks[cell]))
	return result


## Makes a part slightly smaller, so a thin gap shows where bricks meet.
static func get_gap(part: BFPart) -> Transform3D:
	var shrink: Vector3 = Vector3.ONE - Vector3.ONE * GAP / part.body.size.max(Vector3.ONE * 0.1)
	return Transform3D(Basis.from_scale(shrink), part.body.get_center() * (Vector3.ONE - shrink))


## One surface for every painted side.
static func _merge_paint(bricks: BFBrickSet, indices: PackedInt32Array) -> Array[Array]:
	var result: Array[Array] = []
	if bricks.paint_list.is_empty():
		return result
	var materials: Dictionary[String, ShaderMaterial] = {}
	var mesh: ArrayMesh = null
	for index: int in indices:
		var paint: BFBrickPaint = bricks.get_paint(index)
		var part: BFPart = bricks.get_part(index)
		if paint == null or part == null:
			continue
		var surface: BFPaintSurface = BFPaintSurface.for_baked(part, _get_stud_mesh())
		var place: Transform3D = bricks.get_transform(index) * get_gap(part)
		for id: StringName in paint.sides:
			var side: BFPaintSurface.PaintSide = surface.sides.get(id)
			var texture: Texture2D = paint.sides[id].get_texture(side.pixels, side.area) if side != null and paint.sides[id] != null else null
			if texture == null:
				continue
			if mesh == null or mesh.get_surface_count() >= MAX_PAINT_SURFACES:
				mesh = ArrayMesh.new()
				result.append([mesh, null])
			var arrays: Array = surface.get_arrays(id)
			arrays[Mesh.ARRAY_VERTEX] = place * (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array)
			arrays[Mesh.ARRAY_NORMAL] = Transform3D(place.basis.orthonormalized(), Vector3.ZERO) * (arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array)
			var key: String = "%s|%s|%d" % [part.id, id, texture.get_rid().get_id()]
			if not materials.has(key):
				materials[key] = BFPaintSurface.make_material(texture, side.area, false, BFPaintPart.ART_ORDER)
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			mesh.surface_set_material(mesh.get_surface_count() - 1, materials[key])
	return result


static func _merge(bricks: BFBrickSet, indices: PackedInt32Array, cover: Dictionary[Vector3i, Array], with_studs: bool) -> ArrayMesh:
	var buffers: Dictionary[String, Buffer] = {}
	for index: int in indices:
		var part: BFPart = bricks.get_part(index)
		if part == null:
			continue
		var transform: Transform3D = bricks.get_transform(index)
		var code: int = bricks.colors[index]
		var finish: String = BFBrickColors.get_finish(code)
		if not buffers.has(finish):
			buffers[finish] = Buffer.new()
		var buffer: Buffer = buffers[finish]
		var tint: Color = BFBrickColors.get_color(code)
		var body: Transform3D = transform * get_gap(part)
		for surface: Array in _get_arrays(part):
			var is_fixed: bool = surface[1]
			var target: Buffer = buffer
			if is_fixed:
				if not buffers.has("solid"):
					buffers["solid"] = Buffer.new()
				target = buffers["solid"]
			target.add(surface[0] as Array, body, tint, is_fixed)
		if with_studs:
			for stud: Transform3D in part.studs:
				var place: Transform3D = transform * stud
				if not _is_covered(place.origin + place.basis.y.normalized() * 0.04, cover):
					buffer.add(_get_stud(), place, tint, false)
	var mesh: ArrayMesh = ArrayMesh.new()
	for finish: String in buffers:
		if not buffers[finish].indices.is_empty():
			buffers[finish].commit(mesh, finish)
	return mesh


## Body surfaces without studs: [arrays, has its own colors].
static func _get_arrays(part: BFPart) -> Array:
	if not _arrays.has(part.id):
		var list: Array = []
		for surface: int in part.far_mesh.get_surface_count():
			list.append([part.far_mesh.surface_get_arrays(surface), part.far_mesh.surface_get_name(surface) == "fixed"])
		_arrays[part.id] = list
	return _arrays[part.id]


static func _get_stud() -> Array:
	if not _stud.is_empty():
		return _stud
	var points: PackedVector3Array = PackedVector3Array()
	var normals: PackedVector3Array = PackedVector3Array()
	var indices: PackedInt32Array = PackedInt32Array()
	var height: float = 4.0 * BF.LDU
	for side: int in STUD_SIDES:
		var angle: float = TAU * side / STUD_SIDES
		var outward: Vector3 = Vector3(cos(angle), 0.0, sin(angle))
		points.append_array([outward * 6.0 * BF.LDU, outward * 6.0 * BF.LDU + Vector3.UP * height, outward * 6.0 * BF.LDU + Vector3.UP * height])
		normals.append_array([outward, outward, Vector3.UP])
	for side: int in STUD_SIDES:
		var a: int = side * 3
		var b: int = (side + 1) % STUD_SIDES * 3
		indices.append_array([a, b, a + 1, b, b + 1, a + 1])
		if side > 0 and side < STUD_SIDES - 1:
			indices.append_array([2, a + 2, b + 2])
	_stud.resize(Mesh.ARRAY_MAX)
	_stud[Mesh.ARRAY_VERTEX] = points
	_stud[Mesh.ARRAY_NORMAL] = normals
	_stud[Mesh.ARRAY_INDEX] = indices
	return _stud


static func _get_stud_mesh() -> ArrayMesh:
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _get_stud())
	return mesh


static func _collect_solid_boxes(bricks: BFBrickSet, indices: PackedInt32Array) -> Dictionary[Vector3i, Array]:
	var result: Dictionary[Vector3i, Array] = {}
	for index: int in indices:
		var part: BFPart = bricks.get_part(index)
		if part == null or not part.is_solid or BFBrickColors.get_finish(bricks.colors[index]) == "transparent":
			continue
		var box: AABB = bricks.get_brick_aabb(index)
		var first: Vector3i = Vector3i(box.position.floor())
		var last: Vector3i = Vector3i(box.end.floor())
		for x: int in range(first.x, last.x + 1):
			for y: int in range(first.y, last.y + 1):
				for z: int in range(first.z, last.z + 1):
					var cell: Vector3i = Vector3i(x, y, z)
					if not result.has(cell):
						result[cell] = []
					result[cell].append(box)
	return result


static func _is_covered(point: Vector3, cover: Dictionary[Vector3i, Array]) -> bool:
	for box: AABB in cover.get(Vector3i(point.floor()), []):
		if box.has_point(point):
			return true
	return false


## Exact collision for things that do not move.
static func make_static_shape(bricks: BFBrickSet, indices: PackedInt32Array = PackedInt32Array()) -> ConcavePolygonShape3D:
	var faces: PackedVector3Array = PackedVector3Array()
	if indices.is_empty():
		for index: int in bricks.size():
			indices.append(index)
	for index: int in indices:
		var part: BFPart = bricks.get_part(index)
		if part != null:
			for surface: Array in _get_arrays(part):
				var points: PackedVector3Array = (surface[0] as Array)[Mesh.ARRAY_VERTEX]
				for corner: int in (surface[0] as Array)[Mesh.ARRAY_INDEX] as PackedInt32Array:
					faces.append(bricks.get_transform(index) * points[corner])
	var shape: ConcavePolygonShape3D = ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	return shape


## One part as a node, for figures and editors.
static func make_part_node(id: String, color: Color, offset: Transform3D = Transform3D.IDENTITY) -> MeshInstance3D:
	var node: MeshInstance3D = MeshInstance3D.new()
	var part: BFPart = BFParts.get_part(id)
	node.transform = offset
	if part == null:
		BFLog.warn(&"bricks", "Unknown part '%s'." % id)
		return node
	node.mesh = part.mesh
	for surface: int in part.mesh.get_surface_count():
		var is_fixed: bool = part.mesh.surface_get_name(surface) == "fixed"
		node.set_surface_override_material(surface, BFBrickColors.get_vertex_material() if is_fixed else BFShape.material(color))
	return node
