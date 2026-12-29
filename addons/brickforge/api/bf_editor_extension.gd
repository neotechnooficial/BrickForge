@tool
class_name BFEditorExtension
extends RefCounted
## Base class for the "editor_entry" script of a module. It adds things to the BrickForge editors.

var manifest: BFModuleManifest

## Extra pages of the workspace: title -> function that returns a Control.
var pages: Dictionary[String, Callable] = {}
## Rules for the Solvability Checker, called as rule(solver: BFSolver, object: BFObjectData, info: BFSolveInfo).
var solver_rules: Array[Callable] = []
## Checks for Validate Project, called as check() -> PackedStringArray with one line per problem.
var project_checks: Array[Callable] = []


## Override this. Fill the lists above, or use the API like a normal module.
func _register(_api: BFApi) -> void:
	pass


func add_page(title: String, factory: Callable) -> void:
	pages[title] = factory


## Adds a property to every object of a class, such as "xp_reward" to "BFEnemySpawn".
## The game only knows values that differ from the default. To have the default there too, call api.objects.add_property() in module.gd instead.
func add_property(object_class: StringName, name: StringName, default_value: Variant) -> void:
	BF.api.objects.add_property(object_class, name, default_value)


func add_solver_rule(rule: Callable) -> void:
	solver_rules.append(rule)


func add_project_check(check: Callable) -> void:
	project_checks.append(check)
