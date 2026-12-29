@tool
class_name BFLDrawReader
extends RefCounted
## Turns LDraw files into geometry. Handles line types 0 to 5, sub-files, MPD models and BFC winding.
## Input is untrusted: every limit below stops broken or hostile files.

const MAX_DEPTH: int = 24
const MAX_TRIANGLES: int = 400000
const MAX_LINES: int = 200000
## LDraw looks along -Y and uses its own unit. This also turns the front of figures towards +Z.
const TO_GODOT: Basis = Basis(Vector3(BF.LDU, 0.0, 0.0), Vector3(0.0, -BF.LDU, 0.0), Vector3(0.0, 0.0, -BF.LDU))

class Command:
	extends RefCounted
	var type: int
	var color: int
	var numbers: PackedFloat32Array
	var file: String
	var inverted: bool
	## Winding of the file at this line.
	var is_clockwise: bool


class ParsedFile:
	extends RefCounted
	var commands: Array[Command] = []
	var is_certified: bool = false
	var headers: PackedStringArray = PackedStringArray()


var source_list: Array[BFLDrawSource] = []

var _files: Dictionary[String, ParsedFile] = {}
## Models inside an MPD file.
var _embedded: Dictionary[String, String] = {}
var _geometry: BFLDrawGeometry


func _init(sources: Array[BFLDrawSource]) -> void:
	source_list = sources


func has_file(name: String) -> bool:
	return not _find(name).is_empty()


## Reads a part by file name, such as "3001.dat".
func read_part(name: String) -> BFLDrawGeometry:
	_geometry = BFLDrawGeometry.new()
	var root: ParsedFile = _load(name)
	if root == null:
		_geometry.warnings.append("Not found: %s" % name)
		return _geometry
	_read_headers(root)
	_walk(root, Transform3D(TO_GODOT, Vector3.ZERO), BFLDrawGeometry.MAIN_COLOR, false, false, 0, [name.to_lower()])
	return _geometry


## Reads a model as a list of parts: [part name, color code, Transform3D].
## The first file of an MPD is the main model.
func read_model(text: String) -> Array[Array]:
	_embedded = split_mpd(text)
	_files.clear()
	_geometry = BFLDrawGeometry.new()
	var result: Array[Array] = []
	var main: String = _embedded.keys()[0] if not _embedded.is_empty() else ""
	var root: ParsedFile = _parse(_embedded[main]) if not main.is_empty() else _parse(text)
	_collect_parts(root, Transform3D.IDENTITY, BFLDrawGeometry.MAIN_COLOR, 0, [main], result)
	return result


func get_warnings() -> PackedStringArray:
	return _geometry.warnings if _geometry != null else PackedStringArray()


static func split_mpd(text: String) -> Dictionary[String, String]:
	var result: Dictionary[String, String] = {}
	var name: String = ""
	var lines: PackedStringArray = PackedStringArray()
	for line: String in text.split("\n"):
		var clean: String = line.strip_edges()
		if clean.begins_with("0 FILE "):
			if not name.is_empty():
				result[name] = "\n".join(lines)
			name = clean.substr(7).strip_edges().replace("\\", "/").to_lower()
			lines.clear()
		else:
			lines.append(clean)
	if not name.is_empty():
		result[name] = "\n".join(lines)
	return result


func _collect_parts(file: ParsedFile, transform: Transform3D, color: int, depth: int, chain: Array[String], result: Array[Array]) -> void:
	if depth > MAX_DEPTH or result.size() > 20000:
		return
	for command: Command in file.commands:
		if command.type != 1:
			continue
		var child: Transform3D = transform * _to_transform(command.numbers)
		var child_color: int = color if command.color == BFLDrawGeometry.MAIN_COLOR else command.color
		if _embedded.has(command.file) and command.file not in chain:
			_collect_parts(_parse(_embedded[command.file]), child, child_color, depth + 1, chain + ([command.file] as Array[String]), result)
		else:
			var to_ldu: Transform3D = Transform3D(TO_GODOT, Vector3.ZERO)
			result.append([command.file, child_color, to_ldu * child * to_ldu.affine_inverse()])


func _find(name: String) -> String:
	for index: int in source_list.size():
		var key: String = source_list[index].find(name)
		if not key.is_empty():
			return "%d|%s" % [index, key]
	return ""


func _load(name: String) -> ParsedFile:
	var clean: String = name.strip_edges().replace("\\", "/").to_lower()
	if _files.has(clean):
		return _files[clean]
	var file: ParsedFile = null
	if _embedded.has(clean):
		file = _parse(_embedded[clean])
	else:
		var found: String = _find(clean)
		if not found.is_empty():
			var text: String = source_list[found.get_slice("|", 0).to_int()].read(found.get_slice("|", 1))
			file = _parse(text)
	_files[clean] = file
	return file


static func _parse(text: String) -> ParsedFile:
	var file: ParsedFile = ParsedFile.new()
	var is_clockwise: bool = false
	var invert_next: bool = false
	var count: int = 0
	for raw: String in text.split("\n"):
		count += 1
		if count > MAX_LINES:
			break
		var line: String = raw.strip_edges().replace("\t", " ")
		if line.is_empty():
			continue
		if line[0] == "0":
			if line.contains("BFC"):
				if line.contains("CERTIFY") and not line.contains("NOCERTIFY"):
					file.is_certified = true
				if line.contains(" CCW"):
					is_clockwise = false
				elif line.contains(" CW"):
					is_clockwise = true
				if line.contains("INVERTNEXT"):
					invert_next = true
			elif file.commands.is_empty() and file.headers.size() < 60:
				file.headers.append(line)
			continue
		var command: Command = _parse_command(line)
		if command != null:
			command.is_clockwise = is_clockwise
			command.inverted = invert_next
			file.commands.append(command)
		invert_next = false
	return file


static func _parse_command(line: String) -> Command:
	var words: PackedStringArray = line.split(" ", false)
	var type: int = words[0].to_int()
	var needed: int = {1: 12, 2: 6, 3: 9, 4: 12, 5: 12}.get(type, 0)
	if needed == 0 or words.size() < needed + 2 + (1 if type == 1 else 0):
		return null
	var command: Command = Command.new()
	command.type = type
	command.color = _parse_color(words[1])
	command.numbers = PackedFloat32Array()
	for index: int in needed:
		if not words[index + 2].is_valid_float():
			return null
		var number: float = words[index + 2].to_float()
		if not is_finite(number) or absf(number) > 1000000.0:
			return null
		command.numbers.append(number)
	if type == 1:
		command.file = " ".join(words.slice(14)).replace("\\", "/").to_lower()
	return command


## Direct colors look like 0x2FF0000. They are stored as negative numbers.
static func _parse_color(word: String) -> int:
	if word.begins_with("0x2") or word.begins_with("0x3"):
		return -1 - (word.hex_to_int() & 0xFFFFFF)
	return word.to_int()


static func _to_transform(n: PackedFloat32Array) -> Transform3D:
	return Transform3D(
		Vector3(n[3], n[6], n[9]), Vector3(n[4], n[7], n[10]), Vector3(n[5], n[8], n[11]), Vector3(n[0], n[1], n[2]))


func _walk(file: ParsedFile, transform: Transform3D, color: int, inverted: bool, in_stud: bool, depth: int, chain: Array[String]) -> void:
	if depth > MAX_DEPTH:
		_geometry.warnings.append("Too many nested files.")
		return
	var is_mirrored: bool = transform.basis.determinant() < 0.0
	for command: Command in file.commands:
		if _geometry.colors.size() > MAX_TRIANGLES:
			_geometry.warnings.append("Too many triangles. The rest was left out.")
			return
		var n: PackedFloat32Array = command.numbers
		var tint: int = color if command.color == BFLDrawGeometry.MAIN_COLOR else command.color
		var flip: bool = command.is_clockwise != (is_mirrored != inverted)
		match command.type:
			1:
				_walk_reference(command, transform, tint, inverted, in_stud, depth, chain)
			2:
				_geometry.hard_edges[BFLDrawGeometry.edge_key(transform * Vector3(n[0], n[1], n[2]), transform * Vector3(n[3], n[4], n[5]))] = true
			5:
				_geometry.smooth_edges[BFLDrawGeometry.edge_key(transform * Vector3(n[0], n[1], n[2]), transform * Vector3(n[3], n[4], n[5]))] = true
			3:
				_add(transform * Vector3(n[0], n[1], n[2]), transform * Vector3(n[3], n[4], n[5]), transform * Vector3(n[6], n[7], n[8]), tint, flip, in_stud)
			4:
				var a: Vector3 = transform * Vector3(n[0], n[1], n[2])
				var b: Vector3 = transform * Vector3(n[3], n[4], n[5])
				var c: Vector3 = transform * Vector3(n[6], n[7], n[8])
				var d: Vector3 = transform * Vector3(n[9], n[10], n[11])
				_add(a, b, c, tint, flip, in_stud)
				_add(a, c, d, tint, flip, in_stud)


func _walk_reference(command: Command, transform: Transform3D, tint: int, inverted: bool, in_stud: bool, depth: int, chain: Array[String]) -> void:
	var name: String = command.file
	# Brand logos are never used.
	if name in chain or name.get_file().begins_with("logo"):
		return
	var child: ParsedFile = _load(name)
	if child == null:
		if _geometry.warnings.size() < 20:
			_geometry.warnings.append("Missing file: %s" % name)
		return
	var place: Transform3D = transform * _to_transform(command.numbers)
	var starts_stud: bool = is_top_stud(name)
	if starts_stud and not in_stud:
		var up: Vector3 = (place.basis * Vector3.UP * -1.0).normalized()
		_geometry.studs.append(Transform3D(_basis_with_up(up), place.origin))
	_walk(child, place, tint, inverted != command.inverted, in_stud or starts_stud, depth + 1, chain + ([name] as Array[String]))


## Studs that other bricks click onto. stud3, stud4 and similar are tubes below a brick.
static func is_top_stud(name: String) -> bool:
	var base: String = name.get_file().get_basename()
	return base in ["stud", "stud2", "stud2a", "studa", "stud6", "stud6a", "stud10", "stud13", "stud15", "stud17a", "studel", "studp01"]


static func _basis_with_up(up: Vector3) -> Basis:
	var side: Vector3 = Vector3.FORWARD if absf(up.y) > 0.9 else Vector3.UP
	var x: Vector3 = up.cross(side).normalized()
	return Basis(x, up, x.cross(up)).orthonormalized()


func _add(a: Vector3, b: Vector3, c: Vector3, color: int, flip: bool, in_stud: bool) -> void:
	if (b - a).cross(c - a).length_squared() < 1e-14:
		return
	_geometry.points.append_array([a, c, b] if flip else [a, b, c])
	_geometry.colors.append(color)
	_geometry.is_stud.append(1 if in_stud else 0)


func _read_headers(file: ParsedFile) -> void:
	for index: int in file.headers.size():
		var line: String = file.headers[index].substr(1).strip_edges()
		if index == 0:
			_geometry.title = _collapse(line)
		elif line.begins_with("Author:"):
			_geometry.author = line.trim_prefix("Author:").strip_edges()
		elif line.begins_with("!LICENSE"):
			_geometry.license = line.trim_prefix("!LICENSE").strip_edges()
		elif line.begins_with("!CATEGORY"):
			_geometry.category = line.trim_prefix("!CATEGORY").strip_edges()
	if _geometry.category.is_empty():
		_geometry.category = _geometry.title.get_slice(" ", 0)


static func _collapse(text: String) -> String:
	return " ".join(text.split(" ", false))
