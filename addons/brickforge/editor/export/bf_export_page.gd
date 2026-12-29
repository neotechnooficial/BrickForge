@tool
class_name BFExportPage
extends VBoxContainer
## Run, check and export the game.

var exporter: BFExporter = BFExporter.new()

var _results: VBoxContainer = VBoxContainer.new()
var _platform: OptionButton
var _debug: CheckBox = CheckBox.new()
var _status: Label
var _target: String = ""
## After the export the finished game tests itself.
var _is_checking: bool = false


func _ready() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(BFEditorUI.heading("Test"))
	add_child(BFEditorUI.row([
		BFEditorUI.button("▶ Run Game", func() -> void: EditorInterface.play_main_scene()),
		BFEditorUI.button("Validate Project", validate, "Checks levels, quests, files, menus and translations"),
	]))
	add_child(BFEditorUI.heading("Export"))
	_platform = BFEditorUI.option(PackedStringArray(BFExporter.PLATFORMS.keys()), 0, func(_index: int) -> void: _show_template())
	_debug.text = "With error messages"
	_debug.tooltip_text = "Bigger, and shows a window with messages"
	_debug.toggled.connect(func(_on: bool) -> void: _show_template())
	add_child(BFEditorUI.row([
		_platform, _debug, BFEditorUI.button("Export Game", export_game), BFEditorUI.button("Open folder", func() -> void: OS.shell_open(get_folder())),
	]))
	_status = BFEditorUI.label("", true)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_status)
	add_child(BFEditorUI.scroll(_results))
	set_process(false)
	_show_template()


func get_platform() -> String:
	return BFExporter.PLATFORMS.keys()[_platform.selected]


static func get_folder() -> String:
	return ProjectSettings.globalize_path("res://build")


## Modules of this project that contain network code and are switched on.
static func get_network_modules() -> Array[StringName]:
	var result: Array[StringName] = []
	for manifest: BFModuleManifest in BFModuleResolver.discover(BFModuleResolver.PROJECT_ROOT, false):
		if BF.api.config.is_module_enabled(manifest) and BFModuleScanner.uses_network(manifest.folder):
			result.append(manifest.id)
	return result


func _show_template() -> void:
	if not Engine.is_editor_hint():
		return
	if BFExporter.has_template(get_platform(), _debug.button_pressed):
		_status.text = "Ready. The game goes to %s." % get_folder()
	else:
		_status.text = "The export templates for %s are missing. Open Editor → Manage Export Templates and press Download and Install. They come from godotengine.org." % get_platform()


func validate() -> void:
	_status.text = "Checking…"
	await get_tree().process_frame
	show_report(BFValidator.run(self))


func show_report(report: BFValidator) -> void:
	BFEditorUI.clear(_results)
	var signs: Array[String] = ["✘", "⚠", "•"]
	var colors: Array[Color] = [Color("ff6a5a"), Color("ffcc55"), Color("9ab0c4")]
	var sorted: Array[Array] = report.findings.duplicate()
	sorted.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]))
	for entry: Array in sorted:
		var line: Label = BFEditorUI.label("%s  %s: %s" % [signs[entry[0]], entry[1], entry[2]])
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.modulate = colors[entry[0]]
		_results.add_child(line)
	_status.text = "%d mistakes, %d warnings" % [report.count(BFValidator.Kind.ERROR), report.count(BFValidator.Kind.WARNING)] if not sorted.is_empty() else "✔ Everything is fine."


func export_game() -> void:
	if exporter.is_running():
		return
	var platform: String = get_platform()
	if not BFExporter.has_template(platform, _debug.button_pressed):
		_show_template()
		return
	var result: Error = BFExporter.prepare_preset(platform)
	# Godot does not import what lies below a folder with this file.
	DirAccess.make_dir_recursive_absolute("res://build")
	if not FileAccess.file_exists("res://build/.gdignore"):
		FileAccess.open("res://build/.gdignore", FileAccess.WRITE).close()
	_target = get_folder().path_join(platform.to_lower()).path_join(BFExporter.get_file_name(BF.api.config.game_name, platform))
	if result == OK:
		result = exporter.start(platform, _debug.button_pressed, _target)
	if result != OK:
		_status.text = "The export could not start: %s" % error_string(result)
		return
	_status.text = "Exporting for %s…" % platform
	BFEditorUI.clear(_results)
	for id: StringName in get_network_modules():
		_results.add_child(BFEditorUI.label("⚠  Module %s uses the network. It will be part of the game." % id))
	set_process(true)


func _process(_delta: float) -> void:
	exporter.poll()
	if exporter.is_running():
		return
	set_process(false)
	exporter.poll()
	var is_fine: bool = exporter.get_exit_code() == 0
	if _is_checking:
		_is_checking = false
		if is_fine and exporter.output.contains("BF_CHECK OK"):
			_status.text = "✔ Exported and tested: %s" % _target
			return
		_show_failure("✘ The game was exported, but its self-test failed.")
	elif is_fine and FileAccess.file_exists(_target):
		if BFExporter.can_run_here(get_platform()) and exporter.start_check(_target) == OK:
			_is_checking = true
			_status.text = "Exported. The game tests itself…"
			set_process(true)
			return
		_status.text = "✔ Exported to %s" % _target
	else:
		_show_failure("✘ The export failed.")


func _show_failure(message: String) -> void:
	_status.text = message
	BFEditorUI.clear(_results)
	var text: Label = BFEditorUI.label(exporter.output.right(4000))
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_results.add_child(text)
