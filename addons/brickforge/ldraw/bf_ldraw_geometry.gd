@tool
class_name BFLDrawGeometry
extends RefCounted
## Triangles of a part in Godot units, before they become meshes.

## Color code of the part itself.
const MAIN_COLOR: int = 16

## Three points per triangle.
var points: PackedVector3Array = PackedVector3Array()
## One color code per triangle.
var colors: PackedInt32Array = PackedInt32Array()
## 1 when the triangle belongs to a stud on top.
var is_stud: PackedByteArray = PackedByteArray()
var hard_edges: Dictionary[String, bool] = {}
var smooth_edges: Dictionary[String, bool] = {}
## Stud positions with their direction as the Y axis.
var studs: Array[Transform3D] = []
var title: String = ""
var author: String = ""
var license: String = ""
var category: String = ""
var warnings: PackedStringArray = PackedStringArray()


func get_triangle_count() -> int:
	return colors.size()


func get_aabb() -> AABB:
	if points.is_empty():
		return AABB()
	var box: AABB = AABB(points[0], Vector3.ZERO)
	for point: Vector3 in points:
		box = box.expand(point)
	return box


## Box without the studs on top.
func get_body_aabb() -> AABB:
	var box: AABB = AABB()
	var is_first: bool = true
	for index: int in points.size():
		@warning_ignore("integer_division")
		if is_stud[index / 3]:
			continue
		box = AABB(points[index], Vector3.ZERO) if is_first else box.expand(points[index])
		is_first = false
	return box if not is_first else get_aabb()


static func point_key(point: Vector3) -> Vector3i:
	return Vector3i((point * 5000.0).round())


static func edge_key(a: Vector3, b: Vector3) -> String:
	var first: Vector3i = point_key(a)
	var second: Vector3i = point_key(b)
	return "%s%s" % [first, second] if first < second else "%s%s" % [second, first]


## Removes the hollow inside of solid bricks. It is never seen and costs most triangles.
func remove_inside() -> void:
	var box: AABB = get_body_aabb()
	var inset: float = 3.5 * BF.LDU
	var inner: AABB = AABB(box.position + Vector3(inset, -inset, inset), box.size - Vector3(inset * 2.0, 0.0, inset * 2.0))
	var kept_points: PackedVector3Array = PackedVector3Array()
	var kept_colors: PackedInt32Array = PackedInt32Array()
	var kept_studs: PackedByteArray = PackedByteArray()
	var bottom: float = box.position.y + 0.001
	for index: int in colors.size():
		var a: Vector3 = points[index * 3]
		var b: Vector3 = points[index * 3 + 1]
		var c: Vector3 = points[index * 3 + 2]
		var is_inside: bool = inner.has_point(a) and inner.has_point(b) and inner.has_point(c)
		# The rim below is replaced by one closed face.
		var is_bottom: bool = a.y < bottom and b.y < bottom and c.y < bottom
		if (is_inside or is_bottom) and not is_stud[index]:
			continue
		kept_points.append_array([a, b, c])
		kept_colors.append(colors[index])
		kept_studs.append(is_stud[index])
	points = kept_points
	colors = kept_colors
	is_stud = kept_studs
	_close_bottom(box)


## Closes the underside along the outline of the part.
func _close_bottom(box: AABB) -> void:
	var outline: PackedVector2Array = PackedVector2Array()
	for index: int in points.size():
		if points[index].y < box.position.y + 0.002:
			outline.append(Vector2(points[index].x, points[index].z))
	var hull: PackedVector2Array = Geometry2D.convex_hull(outline)
	for index: int in range(1, hull.size() - 2):
		var corners: Array[Vector3] = []
		for corner: Vector2 in [hull[0], hull[index], hull[index + 1]] as Array[Vector2]:
			corners.append(Vector3(corner.x, box.position.y, corner.y))
		if (corners[2] - corners[0]).cross(corners[1] - corners[0]).y > 0.0:
			corners.reverse()
		points.append_array(corners)
		colors.append(MAIN_COLOR)
		is_stud.append(0)


## Surface 0 has the main color, surface 1 has fixed colors stored per vertex.
func make_mesh(with_studs: bool = true) -> ArrayMesh:
	var normals: PackedVector3Array = compute_normals()
	var mesh: ArrayMesh = ArrayMesh.new()
	for fixed: bool in [false, true] as Array[bool]:
		var tool: SurfaceTool = SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var count: int = 0
		for index: int in colors.size():
			if (colors[index] != MAIN_COLOR) != fixed or (is_stud[index] and not with_studs):
				continue
			var tint: Color = BFBrickColors.get_color(colors[index]) if fixed else Color.WHITE
			# Godot shows clockwise triangles, LDraw uses counter-clockwise.
			for corner: int in [0, 2, 1] as Array[int]:
				tool.set_color(tint)
				tool.set_normal(normals[index * 3 + corner])
				tool.add_vertex(points[index * 3 + corner])
			count += 1
		if count > 0:
			tool.index()
			tool.commit(mesh)
			mesh.surface_set_name(mesh.get_surface_count() - 1, "fixed" if fixed else "main")
	return mesh


## Corner normals. Faces are joined across an edge unless LDraw draws a line there.
func compute_normals() -> PackedVector3Array:
	var count: int = colors.size()
	var face_normals: PackedVector3Array = PackedVector3Array()
	face_normals.resize(count)
	var faces_of_edge: Dictionary[String, PackedInt32Array] = {}
	for index: int in count:
		var a: Vector3 = points[index * 3]
		var b: Vector3 = points[index * 3 + 1]
		var c: Vector3 = points[index * 3 + 2]
		# Not normalized: larger faces count more.
		face_normals[index] = (b - a).cross(c - a)
		for edge: Array in [[a, b], [b, c], [c, a]]:
			var key: String = edge_key(edge[0] as Vector3, edge[1] as Vector3)
			var list: PackedInt32Array = faces_of_edge.get(key, PackedInt32Array())
			list.append(index)
			faces_of_edge[key] = list
	var result: PackedVector3Array = PackedVector3Array()
	result.resize(count * 3)
	for index: int in count:
		for corner: int in 3:
			result[index * 3 + corner] = _corner_normal(index, points[index * 3 + corner], face_normals, faces_of_edge)
	return result


## Walks around a corner over smooth edges and adds up the faces.
func _corner_normal(start: int, point: Vector3, face_normals: PackedVector3Array, faces_of_edge: Dictionary[String, PackedInt32Array]) -> Vector3:
	var key: Vector3i = point_key(point)
	var visited: Dictionary[int, bool] = {start: true}
	var waiting: PackedInt32Array = PackedInt32Array([start])
	var sum: Vector3 = Vector3.ZERO
	while not waiting.is_empty() and visited.size() < 64:
		var face: int = waiting[-1]
		waiting.remove_at(waiting.size() - 1)
		sum += face_normals[face]
		for corner: int in 3:
			var a: Vector3 = points[face * 3 + corner]
			var b: Vector3 = points[face * 3 + (corner + 1) % 3]
			if point_key(a) != key and point_key(b) != key:
				continue
			var edge: String = edge_key(a, b)
			if hard_edges.has(edge):
				continue
			for other: int in faces_of_edge[edge]:
				if visited.has(other):
					continue
				var limit: float = 0.2 if smooth_edges.has(edge) else 0.7
				if face_normals[face].normalized().dot(face_normals[other].normalized()) > limit:
					visited[other] = true
					waiting.append(other)
	return sum.normalized() if not sum.is_zero_approx() else Vector3.UP
