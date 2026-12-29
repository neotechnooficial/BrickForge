@tool
extends EditorPlugin
## Registers the BrickForge workspace and the kernel autoloads.

const KERNEL: String = "res://addons/brickforge/kernel/"
## Order matters: the kernel starts last and expects the others to exist.
const AUTOLOADS: Array[Array] = [
	["BFEvents", "bf_event_bus.gd"],
	["BFRegistry", "bf_registry_service.gd"],
	["BFSave", "bf_save_service.gd"],
	["BFTime", "bf_time_service.gd"],
	["BFPlayers", "bf_players_service.gd"],
	["BFCamera", "bf_camera_service.gd"],
	["BFFlow", "bf_flow_service.gd"],
	["BFKernel", "bf_kernel_service.gd"],
]

var _studio: BFStudio
var _logic_debugger: BFLogicDebugger


func _enable_plugin() -> void:
	for autoload: Array in AUTOLOADS:
		var autoload_name: String = autoload[0]
		if not ProjectSettings.has_setting("autoload/" + autoload_name):
			add_autoload_singleton(autoload_name, KERNEL + str(autoload[1]))
	_set_defaults()


## A new project starts with the title screen at once. Settings that somebody has chosen stay as they are.
static func _set_defaults() -> void:
	for entry: Array in [["application/run/main_scene", "res://addons/brickforge/runtime/title.tscn", ""], ["display/window/stretch/mode", "canvas_items", "disabled"], ["display/window/stretch/aspect", "expand", "keep"]] as Array[Array]:
		if ProjectSettings.get_setting(str(entry[0]), entry[2]) == entry[2]:
			ProjectSettings.set_setting(str(entry[0]), entry[1])
	ProjectSettings.save()


func _disable_plugin() -> void:
	for index: int in range(AUTOLOADS.size() - 1, -1, -1):
		remove_autoload_singleton(str(AUTOLOADS[index][0]))


func _enter_tree() -> void:
	_studio = BFStudio.new()
	_studio.name = "BrickForge"
	_studio.undo_redo = get_undo_redo()
	_logic_debugger = BFLogicDebugger.new()
	add_debugger_plugin(_logic_debugger)
	_studio.logic_debugger = _logic_debugger
	EditorInterface.get_editor_main_screen().add_child(_studio)
	_make_visible(false)


func _exit_tree() -> void:
	if _logic_debugger != null:
		remove_debugger_plugin(_logic_debugger)
		_logic_debugger = null
	if _studio != null:
		_studio.queue_free()
		_studio = null


func _has_main_screen() -> bool:
	return true


func _get_plugin_name() -> String:
	return "BrickForge"


func _get_plugin_icon() -> Texture2D:
	return EditorInterface.get_editor_theme().get_icon(&"GridMap", &"EditorIcons")


func _make_visible(visible: bool) -> void:
	if _studio != null:
		_studio.visible = visible
