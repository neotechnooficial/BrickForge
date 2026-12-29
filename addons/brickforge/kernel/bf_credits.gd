@tool
class_name BFCredits
extends RefCounted
## Authors of the files that were imported on the Assets page.

const FILE: String = "credits.json"


static func read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var data: Variant = BFSafeData.parse_json(FileAccess.get_file_as_string(path))
	return data if data is Dictionary else {}


## Lines for the credits screen.
static func get_text(content_root: String) -> String:
	var lines: PackedStringArray = PackedStringArray()
	var credits: Dictionary = read(content_root.path_join("assets").path_join(FILE))
	for path: Variant in credits:
		if credits[path] is Dictionary:
			var entry: Dictionary = credits[path]
			lines.append("%s: %s, %s" % [str(path).get_file(), entry.get("author", "?"), entry.get("license", "?")])
	return "\n".join(lines)
