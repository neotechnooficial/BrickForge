@tool
class_name BFModuleManifest
extends RefCounted
## Parsed and validated module.json. It is data only: reading it never runs module code.

const FILE_NAME: String = "module.json"
const MAX_BYTES: int = 64 * 1024

var id: StringName
var display_name: String
var version: String
var api_version: String
var author: String
var description: String
## Dependency id -> version range.
var depends: Dictionary[StringName, String] = {}
var conflicts: Array[StringName] = []
var entry: String
var editor_entry: String
var settings_schema: String

var folder: String
var built_in: bool = false
var errors: PackedStringArray = PackedStringArray()


func is_valid() -> bool:
	return errors.is_empty()


static func from_folder(module_folder: String, is_built_in: bool = false) -> BFModuleManifest:
	var file: FileAccess = FileAccess.open(module_folder.path_join(FILE_NAME), FileAccess.READ)
	if file == null:
		return _failed(module_folder, is_built_in, "Cannot open module.json.")
	if file.get_length() > MAX_BYTES:
		return _failed(module_folder, is_built_in, "module.json is larger than 64 KB.")
	return from_text(file.get_as_text(), module_folder, is_built_in)


static func from_text(text: String, module_folder: String, is_built_in: bool = false) -> BFModuleManifest:
	var json: JSON = JSON.new()
	if json.parse(text) != OK:
		return _failed(module_folder, is_built_in, "module.json, line %d: %s" % [json.get_error_line() + 1, json.get_error_message()])
	if json.data is not Dictionary:
		return _failed(module_folder, is_built_in, "module.json must contain an object.")
	var data: Dictionary = json.data
	var result: BFModuleManifest = BFModuleManifest.new()
	result.folder = module_folder
	result.built_in = is_built_in
	result._read(data)
	return result


static func _failed(module_folder: String, is_built_in: bool, message: String) -> BFModuleManifest:
	var result: BFModuleManifest = BFModuleManifest.new()
	result.id = StringName(module_folder.get_file())
	result.folder = module_folder
	result.built_in = is_built_in
	result.errors.append(message)
	return result


func _read(data: Dictionary) -> void:
	id = StringName(_text(data, "id", true))
	display_name = _text(data, "name", true)
	version = _text(data, "version", true)
	api_version = _text(data, "api_version", true)
	author = _text(data, "author")
	description = _text(data, "description")
	entry = _script_path(data, "entry", true)
	editor_entry = _script_path(data, "editor_entry")
	settings_schema = _script_path(data, "settings_schema")
	for item: String in _text_list(data, "depends"):
		var parts: PackedStringArray = item.split("@", true, 1)
		var version_range: String = parts[1] if parts.size() == 2 else "*"
		if not BFIds.is_namespaced(parts[0]) or not BFSemver.is_valid_range(version_range):
			errors.append("Bad dependency '%s'. Use 'some.module' or 'some.module@^1.0'." % item)
			continue
		depends[StringName(parts[0])] = version_range
	for item: String in _text_list(data, "conflicts"):
		conflicts.append(StringName(item))

	if not id.is_empty():
		if not BFIds.is_namespaced(id):
			errors.append("Bad id '%s'. Use lowercase words with a dot, like 'author.module'." % id)
		elif folder.get_file() != String(id):
			errors.append("The folder must have the same name as the id '%s'." % id)
	if not version.is_empty() and not BFSemver.is_valid(version):
		errors.append("Bad version '%s'. Use numbers like 1.0.0." % version)
	if not api_version.is_empty() and not BFSemver.is_valid_range(api_version):
		errors.append("Bad api_version '%s'. Use a range like ^1.0." % api_version)


func _text(data: Dictionary, key: String, required: bool = false) -> String:
	var value: Variant = data.get(key, "")
	if value is not String:
		errors.append("'%s' must be text." % key)
		return ""
	var text: String = value
	if required and text.strip_edges().is_empty():
		errors.append("'%s' is missing." % key)
	return text


func _text_list(data: Dictionary, key: String) -> PackedStringArray:
	var result: PackedStringArray = PackedStringArray()
	var value: Variant = data.get(key, [])
	if value is not Array:
		errors.append("'%s' must be a list." % key)
		return result
	var list: Array = value
	for item: Variant in list:
		if item is String:
			result.append(str(item))
		else:
			errors.append("'%s' may only contain text." % key)
	return result


## Paths must stay inside the module folder.
func _script_path(data: Dictionary, key: String, required: bool = false) -> String:
	var relative: String = _text(data, key, required)
	if relative.is_empty():
		return ""
	if relative.contains(":") or relative.contains("\\") or relative.begins_with("/") or ".." in relative.split("/"):
		errors.append("'%s' must be a path inside the module folder." % key)
		return ""
	if not ResourceLoader.exists(folder.path_join(relative)):
		errors.append("'%s' points to a missing file: %s" % [key, relative])
	return relative
