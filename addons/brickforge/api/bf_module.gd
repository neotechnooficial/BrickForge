@tool
class_name BFModule
extends RefCounted
## Base class of every module entry script. Built-in modules use exactly this class too.

## Set by the kernel before [method _register] runs.
var manifest: BFModuleManifest


## Register content, save sections, services and event subscriptions here.
## Modules listed in "depends" have already registered.
func _register(_api: BFApi) -> void:
	pass


## Runs after every module has registered. Look up content of other modules here.
func _start(_api: BFApi) -> void:
	pass


## Turns a path relative to the module folder into a full path.
## Use it instead of hard-coded project paths so the module works in every project.
func path(relative_path: String) -> String:
	return manifest.folder.path_join(relative_path)
