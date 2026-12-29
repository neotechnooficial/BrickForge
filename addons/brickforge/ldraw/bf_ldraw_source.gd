@tool
class_name BFLDrawSource
extends RefCounted
## Reads LDraw files from a folder or from a zip file, without extracting it.
## File names are checked: nothing outside the source can be read.

const MAX_FILE_BYTES: int = 8 * 1024 * 1024
## Search order for referenced files.
const SEARCH: PackedStringArray = ["parts/", "p/", "models/", ""]

var path: String
var is_open: bool = false

var _zip: ZIPReader
## Lowercase relative name -> real name.
var _names: Dictionary[String, String] = {}


static func open(source_path: String) -> BFLDrawSource:
	var source: BFLDrawSource = BFLDrawSource.new()
	source.path = source_path
	if source_path.get_extension().to_lower() == "zip":
		source._open_zip()
	elif DirAccess.dir_exists_absolute(source_path):
		source._list(source_path, "", 0)
		source.is_open = not source._names.is_empty()
	return source


func _open_zip() -> void:
	_zip = ZIPReader.new()
	if _zip.open(path) != OK:
		return
	for entry: String in _zip.get_files():
		var name: String = entry.replace("\\", "/").to_lower().trim_prefix("ldraw/")
		if is_safe_name(name) and name.get_extension() in ["dat", "ldr", "mpd"]:
			_names[name] = entry
	is_open = true


func _list(folder: String, relative: String, depth: int) -> void:
	if depth > 6:
		return
	for file: String in DirAccess.get_files_at(folder):
		if file.get_extension().to_lower() in ["dat", "ldr", "mpd"]:
			_names[(relative + file).to_lower()] = relative + file
	for child: String in DirAccess.get_directories_at(folder):
		_list(folder.path_join(child), relative + child + "/", depth + 1)


static func is_safe_name(name: String) -> bool:
	return not name.is_empty() and not name.begins_with("/") and not name.contains(":") and ".." not in name.split("/")


## Finds a referenced file. Returns its key or an empty text.
func find(reference: String) -> String:
	var name: String = reference.strip_edges().replace("\\", "/").to_lower()
	if not is_safe_name(name):
		return ""
	for folder: String in SEARCH:
		if _names.has(folder + name):
			return folder + name
	return ""


func read(key: String) -> String:
	if not _names.has(key):
		return ""
	if _zip != null:
		var bytes: PackedByteArray = _zip.read_file(_names[key])
		return bytes.get_string_from_utf8() if bytes.size() <= MAX_FILE_BYTES else ""
	var file: FileAccess = FileAccess.open(path.path_join(_names[key]), FileAccess.READ)
	if file == null or file.get_length() > MAX_FILE_BYTES:
		return ""
	return file.get_as_text()


## Names of all parts, without sub-parts and primitives.
func list_parts() -> PackedStringArray:
	var result: PackedStringArray = PackedStringArray()
	for name: String in _names:
		if name.begins_with("parts/") and name.count("/") == 1:
			result.append(name.trim_prefix("parts/"))
	return result
