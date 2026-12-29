@tool
class_name BFExporter
extends RefCounted
## Prepares export presets and runs the export of Godot in the background.

const PRESETS: String = "res://export_presets.cfg"
## Name -> [Godot platform, architecture, file ending, template for release, template for debug]
const PLATFORMS: Dictionary[String, Array] = {
	"Windows": ["Windows Desktop", "x86_64", ".exe", "windows_release_x86_64.exe", "windows_debug_x86_64.exe"],
	"Linux": ["Linux", "x86_64", ".x86_64", "linux_release.x86_64", "linux_debug.x86_64"],
	"macOS": ["macOS", "universal", ".zip", "macos.zip", "macos.zip"],
}
## Modules, translations and credits are plain files. Godot leaves them out without this.
const INCLUDE: String = "*.json,addons/brickforge/ldraw/CREDITS.txt"
const EXCLUDE: String = ".gutconfig.json,addons/gut/*,tests/*,modules/*/tests/*,tools/*,docs/*,ldraw_library/*,build/*,user_library/*,*.md"

var pipe: Dictionary = {}
var output: String = ""


static func get_template_folder() -> String:
	var version: Dictionary = Engine.get_version_info()
	var name: String = "%d.%d" % [version["major"], version["minor"]]
	if int(version["patch"]) > 0:
		name += ".%d" % version["patch"]
	return EditorInterface.get_editor_paths().get_data_dir().path_join("export_templates").path_join("%s.%s" % [name, version["status"]])


static func has_template(platform: String, is_debug: bool, folder: String = get_template_folder()) -> bool:
	return FileAccess.file_exists(folder.path_join(str(PLATFORMS[platform][4 if is_debug else 3])))


static func get_preset_name(platform: String) -> String:
	return "BrickForge %s" % platform


static func get_file_name(game_name: String, platform: String) -> String:
	var clean: String = game_name.replace(":", " -").validate_filename().strip_edges()
	return (clean if not clean.is_empty() else "Game") + str(PLATFORMS[platform][2])


## Adds a preset for the platform. Existing presets keep everything the owner changed, only the filters are completed.
static func prepare_preset(platform: String, path: String = PRESETS) -> Error:
	var file: ConfigFile = ConfigFile.new()
	if FileAccess.file_exists(path):
		var result: Error = file.load(path)
		if result != OK:
			return result
	var index: int = 0
	while file.has_section("preset.%d" % index):
		if file.get_value("preset.%d" % index, "name", "") == get_preset_name(platform):
			break
		index += 1
	var section: String = "preset.%d" % index
	if not file.has_section(section):
		file.set_value(section, "name", get_preset_name(platform))
		file.set_value(section, "platform", PLATFORMS[platform][0])
		file.set_value(section, "runnable", true)
		file.set_value(section, "dedicated_server", false)
		file.set_value(section, "custom_features", "")
		file.set_value(section, "export_filter", "all_resources")
		file.set_value(section, "include_filter", "")
		file.set_value(section, "exclude_filter", "")
		file.set_value(section, "export_path", "")
		file.set_value(section, "script_export_mode", 2)
		file.set_value(section + ".options", "binary_format/architecture", PLATFORMS[platform][1])
		if platform != "macOS":
			file.set_value(section + ".options", "binary_format/embed_pck", false)
		else:
			file.set_value(section + ".options", "application/bundle_identifier", "org.example.brickgame")
	file.set_value(section, "include_filter", _merge(str(file.get_value(section, "include_filter", "")), INCLUDE))
	file.set_value(section, "exclude_filter", _merge(str(file.get_value(section, "exclude_filter", "")), EXCLUDE))
	return file.save(path)


static func _merge(old: String, wanted: String) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for part: String in (old + "," + wanted).split(",", false):
		if part.strip_edges() not in parts:
			parts.append(part.strip_edges())
	return ",".join(parts)


## Starts Godot without a window. The arguments are passed directly, no shell is involved.
func start(platform: String, is_debug: bool, target: String) -> Error:
	DirAccess.make_dir_recursive_absolute(target.get_base_dir())
	output = ""
	pipe = OS.execute_with_pipe(OS.get_executable_path(), PackedStringArray([
		"--headless", "--path", ProjectSettings.globalize_path("res://"), "--export-debug" if is_debug else "--export-release", get_preset_name(platform), target,
	]), false)
	return OK if not pipe.is_empty() else ERR_CANT_FORK


static func can_run_here(platform: String) -> bool:
	return OS.get_name() == platform and platform != "macOS"


## Runs the exported game without a window. See [BFSelfCheck].
func start_check(target: String) -> Error:
	output = ""
	pipe = OS.execute_with_pipe(target, PackedStringArray(["--headless", "--", BFSelfCheck.ARGUMENT]), false)
	return OK if not pipe.is_empty() else ERR_CANT_FORK


func is_running() -> bool:
	return not pipe.is_empty() and OS.is_process_running(int(pipe["pid"]))


## Reads what Godot said since the last call.
func poll() -> void:
	for stream: String in ["stdio", "stderr"]:
		var file: FileAccess = pipe.get(stream) as FileAccess
		if file == null:
			continue
		var bytes: PackedByteArray = file.get_buffer(65536)
		if not bytes.is_empty():
			output += bytes.get_string_from_utf8()


func get_exit_code() -> int:
	return OS.get_process_exit_code(int(pipe["pid"])) if not pipe.is_empty() else -1
