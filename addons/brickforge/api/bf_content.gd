@tool
class_name BFContent
extends RefCounted
## Finds content resources of a project, such as characters and levels, by their id.

## Category -> folder in the content root.
const FOLDERS: Dictionary[StringName, String] = {
	&"characters": "characters", &"levels": "levels", &"vehicles": "vehicles", &"props": "props",
	&"extras": "extras", &"collectible_types": "collectibles", &"ability_tags": "tags", &"enemies": "enemies", &"bosses": "bosses",
	&"hud_layouts": "hud", &"hud_themes": "themes", &"screens": "screens", &"cutscenes": "cutscenes", &"worlds": "worlds",
	&"quests": "quests", &"figure_parts": "figure_parts", &"abilities": "abilities",
}

var _items: Dictionary[StringName, Dictionary] = {}
var _is_scanning: bool = false
## Items that modules added in code. They stay when the folder is read again.
var _from_modules: Array[Array] = []


## Loads every resource below [param root]. Resources need an "id" property.
func scan(root: String) -> void:
	_is_scanning = true
	for category: StringName in FOLDERS:
		for path: String in list_files(root.path_join(FOLDERS[category])):
			add_file(category, path)
	_is_scanning = false


## Forgets the files of the project and reads them again.
func rescan(root: String) -> void:
	_items.clear()
	for entry: Array in _from_modules:
		_store(entry[0] as StringName, entry[1] as Resource)
	scan(root)


func add_file(category: StringName, path: String) -> Error:
	var resource: Resource = load(path)
	if resource == null:
		BFLog.error(&"content", "Cannot load %s." % path)
		return ERR_CANT_OPEN
	# Sections are stored next to their level.
	if resource is BFLevelData:
		return add(&"sections", resource)
	return add(category, resource)


## Modules call this for content they ship. An item added later replaces one with the same id.
func add(category: StringName, item: Resource) -> Error:
	var id: Variant = item.get(&"id")
	if id == null or str(id).is_empty():
		BFLog.error(&"content", "%s has no id." % item.resource_path)
		return ERR_INVALID_DATA
	if not _is_scanning:
		_from_modules = _from_modules.filter(func(entry: Array) -> bool:
			return entry[0] != category or str((entry[1] as Resource).get(&"id")) != str(id))
		_from_modules.append([category, item])
	_store(category, item)
	return OK


func _store(category: StringName, item: Resource) -> void:
	if not _items.has(category):
		_items[category] = {}
	_items[category][StringName(str(item.get(&"id")))] = item


func remove(category: StringName, id: StringName) -> void:
	if _items.has(category):
		_items[category].erase(id)


func has_item(category: StringName, id: StringName) -> bool:
	return _items.has(category) and _items[category].has(id)


func get_item(category: StringName, id: StringName) -> Resource:
	return _items[category].get(id) if _items.has(category) else null


func get_ids(category: StringName) -> Array[StringName]:
	var ids: Array[StringName] = []
	if _items.has(category):
		ids.assign(_items[category].keys())
	return ids


## All .tres and .res files below a folder. Exported games list them as .remap files.
static func list_files(folder: String) -> PackedStringArray:
	var result: PackedStringArray = PackedStringArray()
	if not DirAccess.dir_exists_absolute(folder):
		return result
	for file: String in DirAccess.get_files_at(folder):
		var name: String = file.trim_suffix(".remap")
		if name.get_extension() in ["tres", "res"]:
			result.append(folder.path_join(name))
	for child: String in DirAccess.get_directories_at(folder):
		result.append_array(list_files(folder.path_join(child)))
	return result
