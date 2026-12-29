@tool
class_name BFModuleWizard
extends RefCounted
## Writes the files of a new module from the templates in addons/brickforge/templates/module.

const TEMPLATES: String = "res://addons/brickforge/templates/module"
## Template -> [file in the module, option that must be on]
const FILES: Dictionary[String, Array] = {
	"module.json.txt": ["module.json", ""],
	"module.gd.txt": ["module.gd", ""],
	"settings.gd.txt": ["{file}_settings.gd", ""],
	"settings.tres.txt": ["data/settings.tres", ""],
	"readme.md.txt": ["README.md", ""],
	"test.gd.txt": ["tests/test_{file}.gd", ""],
	"widget.gd.txt": ["hud/{file}_widget.gd", "widget"],
	"editor.gd.txt": ["editor/editor_ext.gd", "editor"],
}


## Returns an error text, or nothing. [param options] may contain "widget" and "editor".
static func create(author: String, display_name: String, options: PackedStringArray, root: String = BFModuleResolver.PROJECT_ROOT) -> String:
	var id: String = make_id(author, display_name)
	if not BFIds.is_namespaced(StringName(id)):
		return "Write an author and a name with letters."
	var folder: String = root.path_join(id)
	if DirAccess.dir_exists_absolute(folder):
		return "A module with the id '%s' exists already." % id
	var values: Dictionary[String, String] = {
		"id": id, "file": BFEditorUI.to_id(display_name), "class": id.replace(".", "_").to_pascal_case(), "name": display_name.json_escape(), "author": author.json_escape(), "folder": folder,
	}
	for template: String in FILES:
		var option: String = FILES[template][1]
		if not option.is_empty() and option not in options:
			continue
		var text: String = FileAccess.get_file_as_string(TEMPLATES.path_join(template))
		if text.is_empty():
			return "The template %s is missing." % template
		var error: String = BFModulePackages._write(folder.path_join(str(FILES[template][0]).format(values)), fill(text, values, options).to_utf8_buffer())
		if not error.is_empty():
			return error
	return ""


static func make_id(author: String, display_name: String) -> String:
	return "%s.%s" % [BFEditorUI.to_id(author), BFEditorUI.to_id(display_name)]


## Replaces <<name>>. Lines that begin with "?option " stay only when the option is on.
static func fill(text: String, values: Dictionary[String, String], options: PackedStringArray) -> String:
	var lines: PackedStringArray = PackedStringArray()
	for line: String in text.replace("\r\n", "\n").split("\n"):
		if line.begins_with("?"):
			if line.get_slice(" ", 0).trim_prefix("?") not in options:
				continue
			line = line.substr(line.find(" ") + 1)
		for key: String in values:
			line = line.replace("<<%s>>" % key, values[key])
		lines.append(line)
	return "\n".join(lines)
