@tool
class_name BFModelImport
extends RefCounted
## Reads LDraw models (.ldr, .mpd, .dat) into a brick set. Missing parts are converted from the part sources.

const MAX_BYTES: int = 16 * 1024 * 1024

var bricks: BFBrickSet = BFBrickSet.new()
var missing: PackedStringArray = PackedStringArray()
var error: String = ""


static func read(path: String, sources: Array[BFLDrawSource] = []) -> BFModelImport:
	var result: BFModelImport = BFModelImport.new()
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() > MAX_BYTES:
		result.error = "The file cannot be read or is too large."
		return result
	result.read_text(file.get_as_text(), sources)
	return result


func read_text(text: String, sources: Array[BFLDrawSource] = []) -> void:
	for entry: Array in BFLDrawReader.new(sources).read_model(text):
		var file_name: String = str(entry[0]).get_file()
		var id: String = find_part(file_name.get_basename(), sources)
		if id.is_empty():
			if file_name not in missing:
				missing.append(file_name)
			continue
		var code: int = entry[1]
		bricks.add(id, 7 if code == BFLDrawGeometry.MAIN_COLOR else code, entry[2] as Transform3D)
	if bricks.size() == 0 and missing.is_empty():
		error = "The file contains no parts."
		return
	# Stand on the ground, in the middle of a stud grid.
	if bricks.size() > 0:
		var box: AABB = bricks.get_aabb()
		var offset: Vector3 = Vector3(
			-snappedf(box.get_center().x, BF.STUD), -box.position.y, -snappedf(box.get_center().z, BF.STUD))
		for index: int in bricks.size():
			var place: Transform3D = bricks.get_transform(index)
			place.origin += offset
			bricks.set_transform(index, place)


## Id of an existing part, converting it first when a source has it.
static func find_part(id: String, sources: Array[BFLDrawSource]) -> String:
	if BFParts.get_part(id) != null:
		return id
	# LDraw renames parts now and then: 3023 and 3023b are the same plate.
	for suffix: String in ["b", "a"] as Array[String]:
		if BFParts.get_part(id + suffix) != null:
			return id + suffix
	for source: BFLDrawSource in sources:
		if not source.find(id + ".dat").is_empty():
			var part: BFPart = BFParts.import_part(source, id + ".dat")
			return part.id if part != null else ""
	return ""


## The part sources of the project that are LDraw libraries.
static func open_sources(paths: PackedStringArray) -> Array[BFLDrawSource]:
	var result: Array[BFLDrawSource] = []
	for path: String in paths:
		var source: BFLDrawSource = BFLDrawSource.open(path)
		if source.is_open:
			result.append(source)
	return result
