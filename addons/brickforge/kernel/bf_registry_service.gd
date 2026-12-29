class_name BFRegistryService
extends Node
## Everything modules add to the engine, grouped by category. Autoload: BFRegistry.

## Ids that designers type by hand, such as "grapple" or "pause", need no module name.
const PLAIN_ID_CATEGORIES: Array[StringName] = [&"ability_tags", &"menu_screens", &"damage_types"]
const BUILT_IN_CATEGORIES: Array[StringName] = [
	&"ability_tags", &"abilities", &"interactables", &"collectible_types", &"currencies",
	&"objectives", &"enemy_behaviors", &"boss_behaviors", &"hud_widgets", &"menu_screens",
	&"logic_nodes", &"editor_panels", &"body_types", &"vehicle_types", &"game_modes", &"object_types", &"minigames",
]

var _categories: Dictionary[StringName, Dictionary] = {}


func _init() -> void:
	for category: StringName in BUILT_IN_CATEGORIES:
		_categories[category] = {}


## Modules can open their own categories.
func add_category(category: StringName) -> Error:
	if _categories.has(category):
		return ERR_ALREADY_EXISTS
	_categories[category] = {}
	return OK


## Adds an entry. Set [param override] to replace an entry from another module on purpose.
func register(category: StringName, id: StringName, entry: Variant, override: bool = false) -> Error:
	if not _categories.has(category):
		BFLog.error(&"registry", "Unknown category '%s'." % category)
		return ERR_DOES_NOT_EXIST
	var id_ok: bool = BFIds.is_namespaced(id)
	if category in PLAIN_ID_CATEGORIES:
		id_ok = id_ok or BFIds.is_plain(id)
	if not id_ok:
		BFLog.error(&"registry", "Bad id '%s' in '%s'. Use 'module.name' in lowercase." % [id, category])
		return ERR_INVALID_PARAMETER
	if _categories[category].has(id) and not override:
		BFLog.error(&"registry", "'%s' already exists in '%s'." % [id, category])
		return ERR_ALREADY_EXISTS
	_categories[category][id] = entry
	return OK


func has_entry(category: StringName, id: StringName) -> bool:
	return _categories.has(category) and _categories[category].has(id)


## Returns the entry or null.
func get_entry(category: StringName, id: StringName) -> Variant:
	return _categories[category].get(id) if _categories.has(category) else null


## Ids of a category in registration order.
func get_ids(category: StringName) -> Array[StringName]:
	var ids: Array[StringName] = []
	if _categories.has(category):
		ids.assign(_categories[category].keys())
	return ids


func get_categories() -> Array[StringName]:
	var ids: Array[StringName] = _categories.keys()
	return ids
