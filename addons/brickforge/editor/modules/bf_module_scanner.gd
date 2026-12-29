@tool
class_name BFModuleScanner
extends RefCounted
## Searches the files of a module for calls that can affect the computer. It reads text and never runs anything.
## A module can hide such calls, so an empty result is no proof of safety.

const MAX_TEXT_BYTES: int = 4 * 1024 * 1024
## Files that can contain scripts.
const TEXT_TYPES: PackedStringArray = ["gd", "tres", "tscn", "cs", "cfg", "gdshader"]
## Files without code.
const HARMLESS_TYPES: PackedStringArray = [
	"json", "md", "txt", "uid", "import", "png", "jpg", "jpeg", "webp", "svg", "wav", "ogg", "mp3", "ttf", "otf", "woff2", "obj", "mtl", "glb", "gltf", "gdshaderinc", "csv", "bfprop", "ldr", "dat",
]
const NETWORK: String = "Uses the network"
## [what it does, pattern]
const RULES: Array[Array] = [
	["Starts or stops programs", "\\bOS\\s*\\.\\s*(execute|execute_with_pipe|create_process|create_instance|kill|shell_open|shell_show_in_file_manager)\\b"],
	[NETWORK, "\\b(HTTPRequest|HTTPClient|StreamPeerTCP|StreamPeerTLS|PacketPeerUDP|PacketPeerDTLS|TCPServer|UDPServer|WebSocketPeer|WebSocketMultiplayerPeer|ENetConnection|ENetMultiplayerPeer|WebRTC\\w+|UPNP)\\b"],
	["Deletes or moves files", "\\b(remove_absolute|rename_absolute|move_to_trash)\\b|\\bDirAccess\\b.*\\.\\s*(remove|rename)\\s*\\("],
	["Changes project settings", "\\bProjectSettings\\s*\\.\\s*(set\\w*|save\\w*|clear)\\b"],
	["Loads packages or native code", "\\b(load_resource_pack|GDExtension\\w*)\\b"],
	["Runs text as code", "\\b(Expression\\s*\\.\\s*new|GDScript\\s*\\.\\s*new|source_code|str_to_var|bytes_to_var_with_objects|JavaScriptBridge)\\b"],
	["Reads the environment", "\\bOS\\s*\\.\\s*(get_environment|set_environment|get_cmdline\\w*|get_system_dir)\\b"],
	["Controls the Godot editor", "\\b(EditorInterface|EditorPlugin|EditorScript)\\b"],
	["Finds classes by name, which can hide other calls", "\\b(ClassDB\\s*\\.\\s*instantiate|Engine\\s*\\.\\s*get_singleton)\\b"],
]


## Every finding is {"kind", "file", "line", "text"}.
static func scan_folder(folder: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for file_name: String in list_files(folder):
		var type: String = file_name.get_extension().to_lower()
		if type in TEXT_TYPES:
			var file: FileAccess = FileAccess.open(folder.path_join(file_name), FileAccess.READ)
			if file == null or file.get_length() > MAX_TEXT_BYTES:
				result.append(_finding("Is too large to be checked", file_name, 0, ""))
			else:
				result.append_array(scan_text(file.get_as_text(), file_name))
		elif type not in HARMLESS_TYPES:
			result.append(_finding("Is a file that cannot be checked", file_name, 0, ""))
	return result


static func scan_text(text: String, file_name: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var patterns: Array[RegEx] = []
	for rule: Array in RULES:
		patterns.append(RegEx.create_from_string(str(rule[1])))
	var files: RegEx = RegEx.create_from_string("\\b(FileAccess\\s*\\.\\s*open\\w*|DirAccess\\s*\\.\\s*\\w+)\\s*\\(\\s*(?!\"(res|user)://)")
	var lines: PackedStringArray = text.split("\n")
	for index: int in lines.size():
		var line: String = lines[index].strip_edges()
		if line.begins_with("#"):
			continue
		for number: int in RULES.size():
			if patterns[number].search(line) != null:
				result.append(_finding(str(RULES[number][0]), file_name, index + 1, line))
		if files.search(line) != null or (line.contains("\"res://") and line.contains("..")):
			result.append(_finding("Opens files at places it chooses itself", file_name, index + 1, line))
		if line.begins_with("script/source"):
			result.append(_finding("Contains a script inside a resource", file_name, index + 1, line))
	return result


static func _finding(kind: String, file_name: String, line: int, text: String) -> Dictionary:
	return {"kind": kind, "file": file_name, "line": line, "text": text.left(160)}


static func uses_network(folder: String) -> bool:
	return scan_folder(folder).any(func(entry: Dictionary) -> bool: return entry["kind"] == NETWORK)


## Readable summary: one line per kind with the places.
static func describe(findings: Array[Dictionary]) -> PackedStringArray:
	var places: Dictionary[String, PackedStringArray] = {}
	for entry: Dictionary in findings:
		var kind: String = entry["kind"]
		var list: PackedStringArray = places.get(kind, PackedStringArray())
		list.append("%s:%d" % [entry["file"], entry["line"]] if int(entry["line"]) > 0 else str(entry["file"]))
		places[kind] = list
	var result: PackedStringArray = PackedStringArray()
	for kind: String in places:
		var shown: PackedStringArray = places[kind].slice(0, 4)
		result.append("%s (%s%s)" % [kind, ", ".join(shown), " and %d more" % (places[kind].size() - 4) if places[kind].size() > 4 else ""])
	return result


## Relative names of all files, sorted. Hidden files are included.
static func list_files(folder: String) -> PackedStringArray:
	var result: PackedStringArray = PackedStringArray()
	_list_into(folder, "", result, 0)
	result.sort()
	return result


static func _list_into(folder: String, inside: String, result: PackedStringArray, depth: int) -> void:
	var directory: DirAccess = DirAccess.open(folder.path_join(inside))
	if directory == null or depth > 12:
		return
	directory.include_hidden = true
	for file_name: String in directory.get_files():
		result.append(inside.path_join(file_name))
	for name: String in directory.get_directories():
		if not directory.is_link(name):
			_list_into(folder, inside.path_join(name), result, depth + 1)
