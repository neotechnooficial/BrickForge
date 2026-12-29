@tool
class_name BFModuleResolver
extends RefCounted
## Finds modules and decides which ones load, and in which order. Never runs module code.

const BUILT_IN_ROOT: String = "res://addons/brickforge/modules"
const PROJECT_ROOT: String = "res://modules"

## Modules to load, dependencies first. Ties are sorted by id, so the order never changes.
var order: Array[BFModuleManifest] = []
## Module id -> reasons why it was rejected.
var errors: Dictionary[StringName, PackedStringArray] = {}


static func discover(root: String, is_built_in: bool) -> Array[BFModuleManifest]:
	var found: Array[BFModuleManifest] = []
	var directory: DirAccess = DirAccess.open(root)
	if directory == null:
		return found
	var names: PackedStringArray = directory.get_directories()
	names.sort()
	for folder_name: String in names:
		var folder: String = root.path_join(folder_name)
		if FileAccess.file_exists(folder.path_join(BFModuleManifest.FILE_NAME)):
			found.append(BFModuleManifest.from_folder(folder, is_built_in))
	return found


static func discover_all() -> Array[BFModuleManifest]:
	var found: Array[BFModuleManifest] = discover(BUILT_IN_ROOT, true)
	found.append_array(discover(PROJECT_ROOT, false))
	return found


static func resolve(manifests: Array[BFModuleManifest], api_version: String) -> BFModuleResolver:
	var result: BFModuleResolver = BFModuleResolver.new()
	result._resolve(manifests, api_version)
	return result


func _resolve(manifests: Array[BFModuleManifest], api_version: String) -> void:
	var candidates: Dictionary[StringName, BFModuleManifest] = {}
	for manifest: BFModuleManifest in manifests:
		if candidates.has(manifest.id):
			_reject(manifest.id, "Another module with this id exists: %s was ignored." % manifest.folder)
			continue
		candidates[manifest.id] = manifest

	for id: StringName in candidates.keys():
		var manifest: BFModuleManifest = candidates[id]
		for message: String in manifest.errors:
			_reject(id, message)
		if manifest.is_valid() and not BFSemver.satisfies(api_version, manifest.api_version):
			_reject(id, "Needs API %s, but this is API %s." % [manifest.api_version, api_version])
			candidates.erase(id)
		elif not manifest.is_valid():
			candidates.erase(id)

	_drop_conflicts(candidates)
	_drop_broken_dependencies(candidates)
	_sort(candidates)


## The module that declares the conflict is the one that stays off.
func _drop_conflicts(candidates: Dictionary[StringName, BFModuleManifest]) -> void:
	var ids: Array[StringName] = _sorted_ids(candidates)
	for id: StringName in ids:
		for other: StringName in candidates[id].conflicts:
			if other != id and candidates.has(other):
				_reject(id, "Conflicts with '%s'. Disable one of them." % other)
				candidates.erase(id)
				break


## Repeats until stable, because dropping one module can break the modules that need it.
func _drop_broken_dependencies(candidates: Dictionary[StringName, BFModuleManifest]) -> void:
	var changed: bool = true
	while changed:
		changed = false
		for id: StringName in _sorted_ids(candidates):
			for needed: StringName in candidates[id].depends:
				var version_range: String = candidates[id].depends[needed]
				if not candidates.has(needed):
					_reject(id, "Needs module '%s', which is missing, disabled or broken." % needed)
				elif not BFSemver.satisfies(candidates[needed].version, version_range):
					_reject(id, "Needs '%s' %s, but found %s." % [needed, version_range, candidates[needed].version])
				else:
					continue
				candidates.erase(id)
				changed = true
				break


func _sort(candidates: Dictionary[StringName, BFModuleManifest]) -> void:
	var waiting: Array[StringName] = _sorted_ids(candidates)
	var loaded: Dictionary[StringName, bool] = {}
	while not waiting.is_empty():
		var next: StringName = &""
		for id: StringName in waiting:
			if candidates[id].depends.keys().all(func(needed: StringName) -> bool: return loaded.has(needed)):
				next = id
				break
		if next.is_empty():
			for id: StringName in waiting:
				_reject(id, "Is part of, or depends on, a dependency loop: %s." % ", ".join(waiting))
			return
		waiting.erase(next)
		loaded[next] = true
		order.append(candidates[next])


func _reject(id: StringName, message: String) -> void:
	var messages: PackedStringArray = errors.get(id, PackedStringArray())
	messages.append(message)
	errors[id] = messages


# StringName sorts by pointer, so compare as String.
func _sorted_ids(candidates: Dictionary[StringName, BFModuleManifest]) -> Array[StringName]:
	var ids: Array[StringName] = candidates.keys()
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	return ids
