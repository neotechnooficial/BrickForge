@tool
class_name BFPropPackage
extends RefCounted
## Saves a prop with its custom parts as one .bfprop file, and reads such files safely.

const VERSION: int = 1
const MAX_BRICKS: int = 50000
const MAX_VERTICES: int = 600000

var prop: BFPropData
var parts: Array[BFPart] = []
var error: String = ""


static func export_prop(prop_data: BFPropData, path: String) -> Error:
	var zip: ZIPPacker = ZIPPacker.new()
	var result: Error = zip.open(path)
	if result != OK:
		return result
	var values: Dictionary = BFSafeData.encode_object(prop_data)
	values["bricks"] = BFSafeData.encode_object(prop_data.bricks)
	_write(zip, "prop.json", {"format": "bfprop", "version": VERSION, "prop": values})
	for id: String in prop_data.bricks.palette:
		var part: BFPart = BFParts.get_part(id)
		if part != null and not ResourceLoader.exists(BFParts.BUILT_IN + id + ".res"):
			_write(zip, "parts/%s.json" % id, encode_part(part))
	return zip.close()


static func _write(zip: ZIPPacker, name: String, data: Dictionary) -> void:
	zip.start_file(name)
	zip.write_file(JSON.stringify(data).to_utf8_buffer())
	zip.close_file()


## Reads a file without saving anything. Check [member error] first.
static func open(path: String) -> BFPropPackage:
	var result: BFPropPackage = BFPropPackage.new()
	var zip: BFSafeZip = BFSafeZip.open(path)
	if not zip.is_ok():
		result.error = zip.error
		return result
	result.error = result._read(zip)
	zip.close()
	return result


func _read(zip: BFSafeZip) -> String:
	var data: Variant = BFSafeData.parse_json(zip.read_text("prop.json"))
	if data is not Dictionary or (data as Dictionary).get("format") != "bfprop" or (data as Dictionary).get("prop") is not Dictionary:
		return "This is not a BrickForge prop."
	if float(str((data as Dictionary).get("version", 0))) > VERSION:
		return "This prop was made with a newer BrickForge."
	var values: Dictionary = data["prop"]
	prop = BFPropData.new()
	BFSafeData.decode_into(prop, values, ["bricks"])
	if values.get("bricks") is Dictionary:
		BFSafeData.decode_into(prop.bricks, values["bricks"] as Dictionary)
	var problem: String = check_bricks(prop.bricks)
	if not problem.is_empty():
		return problem
	if not String(prop.id).is_valid_filename() or not BFIds.is_plain(prop.id):
		prop.id = &"imported_prop"
	for name: String in zip.files:
		if name.begins_with("parts/") and name.get_extension() == "json":
			var part: BFPart = decode_part(BFSafeData.parse_json(zip.read_text(name)))
			if part == null:
				return "The part '%s' is damaged." % name.get_file()
			parts.append(part)
	return ""


static func check_bricks(bricks: BFBrickSet) -> String:
	var count: int = bricks.part_index.size()
	if count > MAX_BRICKS:
		return "The prop has too many bricks."
	if bricks.colors.size() != count or bricks.groups.size() != count or bricks.transforms.size() != count * 12 or bricks.clusters.size() > count or bricks.paints.size() > count:
		return "The brick list is damaged."
	for number: int in bricks.paints:
		if number < 0 or number > bricks.paint_list.size():
			return "The brick list is damaged."
	for index: int in bricks.part_index:
		if index < 0 or index >= bricks.palette.size():
			return "The brick list is damaged."
	for id: String in bricks.palette:
		if not id.is_valid_filename():
			return "The prop uses a part with an invalid name."
	return ""


## Stores the prop and its parts in the project. Existing files get a new name instead of being replaced.
func install(folder: String = "res://game/props") -> String:
	for part: BFPart in parts:
		if BFParts.get_part(part.id) == null:
			DirAccess.make_dir_recursive_absolute(BFParts.IMPORTED)
			ResourceSaver.save(part, BFParts.IMPORTED + part.id + ".res", ResourceSaver.FLAG_COMPRESS)
	BFParts.reload()
	var base: String = String(prop.id)
	var number: int = 2
	while ResourceLoader.exists("%s/%s.tres" % [folder, prop.id]):
		prop.id = StringName("%s_%d" % [base, number])
		number += 1
	DirAccess.make_dir_recursive_absolute(folder)
	var path: String = "%s/%s.tres" % [folder, prop.id]
	return path if ResourceSaver.save(prop, path) == OK else ""


static func encode_part(part: BFPart) -> Dictionary:
	return {
		"id": part.id, "name": part.display_name, "category": part.category, "author": part.author, "license": part.license,
		"is_solid": part.is_solid, "body": [BFSafeData.encode(part.body.position), BFSafeData.encode(part.body.size)],
		"studs": part.studs.map(BFSafeData.encode), "mesh": _encode_mesh(part.mesh), "far_mesh": _encode_mesh(part.far_mesh),
	}


static func _encode_mesh(mesh: ArrayMesh) -> Array:
	var result: Array = []
	for surface: int in mesh.get_surface_count():
		var arrays: Array = mesh.surface_get_arrays(surface)
		result.append({
			"name": mesh.surface_get_name(surface),
			"vertices": Marshalls.raw_to_base64((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).to_byte_array()),
			"normals": Marshalls.raw_to_base64((arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array).to_byte_array()),
			"colors": Marshalls.raw_to_base64((arrays[Mesh.ARRAY_COLOR] as PackedColorArray).to_byte_array()) if arrays[Mesh.ARRAY_COLOR] != null else "",
			"indices": Marshalls.raw_to_base64((arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).to_byte_array()) if arrays[Mesh.ARRAY_INDEX] != null else "",
		})
	return result


static func decode_part(data: Variant) -> BFPart:
	if data is not Dictionary:
		return null
	var values: Dictionary = data
	var part: BFPart = BFPart.new()
	part.id = str(values.get("id", ""))
	if not part.id.is_valid_filename() or part.id.length() > 64 or values.get("body") is not Array or (values["body"] as Array).size() != 2:
		return null
	part.display_name = str(values.get("name", part.id)).left(120)
	part.category = "Imported"
	part.author = str(values.get("author", "")).left(120)
	part.license = str(values.get("license", "")).left(200)
	part.is_solid = values.get("is_solid") == true
	var corner: Variant = BFSafeData.decode(values["body"][0])
	var size: Variant = BFSafeData.decode(values["body"][1])
	if corner is not Vector3 or size is not Vector3:
		return null
	part.body = AABB(corner as Vector3, (size as Vector3).abs())
	if values.get("studs") is Array:
		for stud: Variant in (values["studs"] as Array).slice(0, 2000):
			var place: Variant = BFSafeData.decode(stud)
			if place is Transform3D:
				part.studs.append(place as Transform3D)
	part.mesh = _decode_mesh(values.get("mesh"))
	part.far_mesh = _decode_mesh(values.get("far_mesh"))
	if part.mesh == null or part.far_mesh == null:
		return null
	for surface: int in part.mesh.get_surface_count():
		@warning_ignore("integer_division")
		part.triangles += part.mesh.surface_get_array_index_len(surface) / 3
	return part


static func _decode_mesh(data: Variant) -> ArrayMesh:
	if data is not Array or (data as Array).is_empty() or (data as Array).size() > 8:
		return null
	var mesh: ArrayMesh = ArrayMesh.new()
	for entry: Variant in data as Array:
		if entry is not Dictionary:
			return null
		var surface: Dictionary = entry
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		var vertices: PackedVector3Array = Marshalls.base64_to_raw(str(surface.get("vertices", ""))).to_vector3_array()
		var normals: PackedVector3Array = Marshalls.base64_to_raw(str(surface.get("normals", ""))).to_vector3_array()
		if vertices.is_empty() or vertices.size() > MAX_VERTICES or normals.size() != vertices.size():
			return null
		for point: Vector3 in vertices:
			if not point.is_finite():
				return null
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_NORMAL] = normals
		var colors: PackedColorArray = Marshalls.base64_to_raw(str(surface.get("colors", ""))).to_color_array()
		if colors.size() == vertices.size():
			arrays[Mesh.ARRAY_COLOR] = colors
		var indices: PackedInt32Array = Marshalls.base64_to_raw(str(surface.get("indices", ""))).to_int32_array()
		if indices.size() < 3 or indices.size() % 3 != 0 or indices.size() > MAX_VERTICES * 6:
			return null
		for index: int in indices:
			if index < 0 or index >= vertices.size():
				return null
		arrays[Mesh.ARRAY_INDEX] = indices
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_name(mesh.get_surface_count() - 1, "fixed" if str(surface.get("name")) == "fixed" else "main")
	return mesh
