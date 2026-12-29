@tool
class_name BFMeshPart
extends RefCounted
## Turns a 3D model (.obj, .glb, .gltf) into a brick part with studs on top.

const MAX_TRIANGLES: int = 100000
const MAX_BYTES: int = 64 * 1024 * 1024


## Triangle corners (counter-clockwise) of a model file, or an empty array.
static func read_triangles(path: String) -> PackedVector3Array:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() > MAX_BYTES:
		return PackedVector3Array()
	if path.get_extension().to_lower() == "obj":
		return parse_obj(file.get_as_text())
	file.close()
	var document: GLTFDocument = GLTFDocument.new()
	var state: GLTFState = GLTFState.new()
	if document.append_from_file(path, state) != OK:
		return PackedVector3Array()
	var scene: Node = document.generate_scene(state)
	if scene == null:
		return PackedVector3Array()
	var result: PackedVector3Array = PackedVector3Array()
	_collect(scene, Transform3D.IDENTITY, result)
	scene.free()
	return result


static func _collect(node: Node, place: Transform3D, result: PackedVector3Array) -> void:
	if node is Node3D:
		place = place * (node as Node3D).transform
	var mesh: Mesh = null
	if node is MeshInstance3D:
		mesh = (node as MeshInstance3D).mesh
	elif node is ImporterMeshInstance3D and (node as ImporterMeshInstance3D).mesh != null:
		mesh = (node as ImporterMeshInstance3D).mesh.get_mesh()
	if mesh != null and result.size() < MAX_TRIANGLES * 3:
		var faces: PackedVector3Array = place * mesh.get_faces()
		# Godot lists corners clockwise, models and LDraw the other way.
		for index: int in range(0, faces.size(), 3):
			result.append_array([faces[index], faces[index + 2], faces[index + 1]])
	for child: Node in node.get_children():
		_collect(child, place, result)


static func parse_obj(text: String) -> PackedVector3Array:
	var points: PackedVector3Array = PackedVector3Array()
	var result: PackedVector3Array = PackedVector3Array()
	for line: String in text.split("\n"):
		var words: PackedStringArray = line.strip_edges().split(" ", false)
		if words.is_empty():
			continue
		if words[0] == "v" and words.size() >= 4:
			var point: Vector3 = Vector3(words[1].to_float(), words[2].to_float(), words[3].to_float())
			points.append(point if point.is_finite() else Vector3.ZERO)
		elif words[0] == "f" and words.size() >= 4:
			var corners: PackedVector3Array = PackedVector3Array()
			for word: String in words.slice(1):
				var number: int = word.get_slice("/", 0).to_int()
				var index: int = number - 1 if number > 0 else points.size() + number
				if index >= 0 and index < points.size():
					corners.append(points[index])
			for corner: int in range(1, corners.size() - 1):
				result.append_array([corners[0], corners[corner], corners[corner + 1]])
			if result.size() > MAX_TRIANGLES * 3:
				return PackedVector3Array()
	return result


## [param studs] is the size on the stud grid: columns, height in plates, rows.
## [param stud_rows] switches studs on top on or off.
static func make(id: String, name: String, triangles: PackedVector3Array, studs: Vector3i, with_studs: bool) -> BFPart:
	if triangles.size() < 3 or not id.is_valid_filename():
		return null
	var box: AABB = AABB(triangles[0], Vector3.ZERO)
	for point: Vector3 in triangles:
		box = box.expand(point)
	var goal: Vector3 = Vector3(studs.x * BF.STUD, studs.y * BF.PLATE, studs.z * BF.STUD)
	var factor: Vector3 = goal / box.size.max(Vector3.ONE * 0.0001)
	var geometry: BFLDrawGeometry = BFLDrawGeometry.new()
	for point: Vector3 in triangles:
		# The origin of a part is the middle of its top, like LDraw parts.
		geometry.points.append((point - box.get_center()) * factor + Vector3.DOWN * goal.y * 0.5)
	for index: int in range(0, triangles.size(), 3):
		geometry.colors.append(BFLDrawGeometry.MAIN_COLOR)
		geometry.is_stud.append(0)
	var part: BFPart = BFPart.new()
	part.id = id
	part.display_name = name
	part.category = "Imported"
	part.body = AABB(Vector3(-goal.x * 0.5, -goal.y, -goal.z * 0.5), goal)
	if with_studs:
		for x: int in studs.x:
			for z: int in studs.z:
				part.studs.append(Transform3D(Basis.IDENTITY, Vector3((x + 0.5 - studs.x * 0.5) * BF.STUD, 0.0, (z + 0.5 - studs.z * 0.5) * BF.STUD)))
	part.far_mesh = geometry.make_mesh(false)
	part.mesh = _with_studs(part.far_mesh, part.studs) if with_studs else part.far_mesh
	part.triangles = geometry.get_triangle_count()
	return part


static func _with_studs(body: ArrayMesh, studs: Array[Transform3D]) -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.append_from(body, 0, Transform3D.IDENTITY)
	var stud: CylinderMesh = CylinderMesh.new()
	stud.top_radius = 0.12
	stud.bottom_radius = 0.12
	stud.height = 0.08
	stud.radial_segments = 12
	stud.rings = 0
	var plain: ArrayMesh = ArrayMesh.new()
	var arrays: Array = stud.get_mesh_arrays()
	arrays[Mesh.ARRAY_TEX_UV] = null
	arrays[Mesh.ARRAY_TANGENT] = null
	var white: PackedColorArray = PackedColorArray()
	white.resize((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
	white.fill(Color.WHITE)
	arrays[Mesh.ARRAY_COLOR] = white
	plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	for place: Transform3D in studs:
		tool.append_from(plain, 0, place * Transform3D(Basis.IDENTITY, Vector3.UP * 0.04))
	var mesh: ArrayMesh = tool.commit()
	mesh.surface_set_name(0, "main")
	return mesh
