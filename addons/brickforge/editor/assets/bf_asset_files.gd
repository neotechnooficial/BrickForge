@tool
class_name BFAssetFiles
extends RefCounted
## Pictures, sounds, models and fonts of the project, and who made them.

const KINDS: Dictionary[String, Array] = {
	"Pictures": ["png", "jpg", "jpeg", "webp", "svg"], "Sounds": ["ogg", "wav", "mp3"], "Models": ["glb"], "Fonts": ["ttf", "otf"],
}
const MAX_BYTES: int = 100 * 1024 * 1024

## Imported files go here, in one folder for each kind.
var folder: String


func _init(content_root: String) -> void:
	folder = content_root.path_join("assets")


static func get_kind(path: String) -> String:
	for kind: String in KINDS:
		if path.get_extension().to_lower() in KINDS[kind]:
			return kind
	return ""


static func get_filters() -> PackedStringArray:
	var result: PackedStringArray = PackedStringArray()
	for kind: String in KINDS:
		result.append("*.%s ; %s" % [", *.".join(PackedStringArray(KINDS[kind])), kind])
	return result


## Every file of the content folder, by path.
func list(root: String = "") -> PackedStringArray:
	var start: String = root if not root.is_empty() else folder.get_base_dir()
	var result: PackedStringArray = PackedStringArray()
	for file: String in DirAccess.get_files_at(start):
		if not get_kind(file).is_empty():
			result.append(start.path_join(file))
	for child: String in DirAccess.get_directories_at(start):
		result.append_array(list(start.path_join(child)))
	return result


## Copies a file into the project. Returns the new path, or an empty text with the reason in [param problems].
func import_file(from: String, problems: PackedStringArray) -> String:
	var kind: String = get_kind(from)
	if kind.is_empty():
		problems.append("This kind of file is not supported.")
		return ""
	var file: FileAccess = FileAccess.open(from, FileAccess.READ)
	if file == null:
		problems.append("The file cannot be read.")
		return ""
	if file.get_length() > MAX_BYTES:
		problems.append("The file is larger than 100 MB.")
		return ""
	file.close()
	var base: String = BFEditorUI.to_id(from.get_file().get_basename())
	if base.is_empty():
		base = "file"
	var target: String = folder.path_join(kind.to_lower())
	DirAccess.make_dir_recursive_absolute(target)
	var path: String = "%s/%s.%s" % [target, base, from.get_extension().to_lower()]
	var number: int = 2
	while FileAccess.file_exists(path):
		path = "%s/%s_%d.%s" % [target, base, number, from.get_extension().to_lower()]
		number += 1
	if DirAccess.copy_absolute(from, path) != OK:
		problems.append("The file could not be copied.")
		return ""
	return path


## Files that mention an asset.
func find_users(path: String, root: String = "") -> PackedStringArray:
	var start: String = root if not root.is_empty() else folder.get_base_dir()
	var result: PackedStringArray = PackedStringArray()
	for file: String in DirAccess.get_files_at(start):
		if file.get_extension() in ["tres", "tscn", "gd"] and path in FileAccess.get_file_as_string(start.path_join(file)):
			result.append(start.path_join(file))
	for child: String in DirAccess.get_directories_at(start):
		result.append_array(find_users(path, start.path_join(child)))
	return result


# --- Credits -----------------------------------------------------------------------------------

## path -> {"author", "license"}. The credits screen of the game shows them.
func read_credits() -> Dictionary:
	return BFCredits.read(folder.path_join(BFCredits.FILE))


func set_credit(path: String, author: String, license: String) -> Error:
	var credits: Dictionary = read_credits()
	if author.is_empty() and license.is_empty():
		credits.erase(path)
	else:
		credits[path] = {"author": author, "license": license}
	DirAccess.make_dir_recursive_absolute(folder)
	var file: FileAccess = FileAccess.open(folder.path_join(BFCredits.FILE), FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(credits, "\t", true))
	return OK
