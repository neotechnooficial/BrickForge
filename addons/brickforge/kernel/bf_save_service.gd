class_name BFSaveService
extends Node
## Slot-based JSON saves. Every module owns one versioned section. Autoload: BFSave.
##
## Files are data only and are checked on load. An edited file can never run code.

const FORMAT_VERSION: int = 1
const MAX_BYTES: int = 32 * 1024 * 1024

class Section:
	extends RefCounted
	var version: int
	var defaults: Dictionary
	var migrate: Callable


var directory: String = "user://saves"
var slot_count: int = 3
var current_slot: int = -1
## Text shown to the player after a failed load.
var last_error: String = ""

var _events: BFEventBus
var _sections: Dictionary[StringName, Section] = {}
var _data: Dictionary[StringName, Dictionary] = {}
## Sections of modules that are switched off. They are written back unchanged.
var _unknown_sections: Dictionary = {}


func setup(events: BFEventBus) -> void:
	_events = events
	events.declare(&"game_saved", {&"slot": TYPE_INT})
	events.declare(&"game_loaded", {&"slot": TYPE_INT})


## [param migrate] is called as migrate(from_version: int, data: Dictionary) -> Dictionary.
func register_section(id: StringName, version: int, defaults: Dictionary, migrate: Callable = Callable()) -> Error:
	if _sections.has(id):
		BFLog.error(&"save", "Save section '%s' is already registered." % id)
		return ERR_ALREADY_EXISTS
	if version < 1:
		BFLog.error(&"save", "Save section '%s' needs a version of 1 or more." % id)
		return ERR_INVALID_PARAMETER
	var section: Section = Section.new()
	section.version = version
	section.defaults = defaults.duplicate(true)
	section.migrate = migrate
	_sections[id] = section
	_data[id] = defaults.duplicate(true)
	return OK


## The live data of a section. Change it directly; it is written on the next save.
func get_section(id: StringName) -> Dictionary:
	if not _data.has(id):
		BFLog.error(&"save", "Unknown save section '%s'." % id)
		return {}
	return _data[id]


## Resets all sections and selects a slot. Nothing is written until the first save.
func new_game(slot: int) -> Error:
	if not _is_slot(slot):
		return ERR_INVALID_PARAMETER
	for id: StringName in _sections:
		_data[id] = _sections[id].defaults.duplicate(true)
	_unknown_sections = {}
	current_slot = slot
	return OK


func has_slot(slot: int) -> bool:
	return FileAccess.file_exists(_slot_path(slot)) or FileAccess.file_exists(_slot_path(slot) + ".bak")


## Saves the current slot. Call it at level end and at checkpoints.
func save_game() -> Error:
	if not _is_slot(current_slot):
		BFLog.error(&"save", "No save slot is selected.")
		return ERR_UNCONFIGURED
	var sections: Dictionary = _unknown_sections.duplicate(true)
	for id: StringName in _sections:
		sections[String(id)] = {"version": _sections[id].version, "data": _data[id]}
	var content: Dictionary = {
		"format": FORMAT_VERSION,
		"saved_at": Time.get_datetime_string_from_system(true),
		"sections": sections,
	}
	var result: Error = _write_safely(_slot_path(current_slot), JSON.stringify(content, "\t"))
	if result != OK:
		last_error = "The game could not be saved (%s)." % error_string(result)
		BFLog.error(&"save", last_error)
		return result
	if _events != null:
		_events.emit(&"game_saved", {&"slot": current_slot})
	return OK


## Loads a slot, or its backup when the main file is damaged. On failure the running game is unchanged.
func load_game(slot: int) -> Error:
	last_error = ""
	if not _is_slot(slot):
		return ERR_INVALID_PARAMETER
	if not has_slot(slot):
		last_error = "This save slot is empty."
		return ERR_FILE_NOT_FOUND
	var path: String = _slot_path(slot)
	var result: Error = _load_file(path)
	if result == ERR_FILE_CORRUPT or result == ERR_FILE_NOT_FOUND:
		if FileAccess.file_exists(path + ".bak"):
			var problem: String = last_error
			result = _load_file(path + ".bak")
			if result == OK:
				BFLog.warn(&"save", "Slot %d was damaged. The backup was loaded. %s" % [slot, problem])
	if result != OK:
		BFLog.warn(&"save", "Slot %d was not loaded. %s" % [slot, last_error])
		return result
	last_error = ""
	current_slot = slot
	if _events != null:
		_events.emit(&"game_loaded", {&"slot": slot})
	return OK


func delete_slot(slot: int) -> Error:
	if not _is_slot(slot):
		return ERR_INVALID_PARAMETER
	for path: String in [_slot_path(slot), _slot_path(slot) + ".bak"]:
		if FileAccess.file_exists(path):
			var result: Error = DirAccess.remove_absolute(path)
			if result != OK:
				return result
	return OK


func _is_slot(slot: int) -> bool:
	return slot >= 0 and slot < slot_count


func _slot_path(slot: int) -> String:
	return directory.path_join("slot_%d.json" % slot)


## Writes a temporary file first, so a crash while saving cannot destroy the old save.
func _write_safely(path: String, text: String) -> Error:
	var result: Error = DirAccess.make_dir_recursive_absolute(directory)
	if result != OK:
		return result
	var temporary: String = path + ".tmp"
	var file: FileAccess = FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(text)
	result = file.get_error()
	file.close()
	if result != OK:
		return result
	# Only a readable save may become the backup. Otherwise saving after a recovery
	# would replace the good backup with the damaged file.
	if FileAccess.file_exists(path) and not _read_sections(path).is_empty():
		result = DirAccess.rename_absolute(path, path + ".bak")
		if result != OK:
			return result
	return DirAccess.rename_absolute(temporary, path)


## Returns {"sections": Dictionary}, or an empty dictionary with [member last_error] set.
func _read_sections(path: String) -> Dictionary:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		last_error = "The save file cannot be opened."
		return {}
	if file.get_length() > MAX_BYTES:
		last_error = "The save file is too large."
		return {}
	var json: JSON = JSON.new()
	if json.parse(file.get_as_text()) != OK or json.data is not Dictionary:
		last_error = "The save file is damaged."
		return {}
	var content: Dictionary = json.data
	var format: Variant = content.get("format")
	if format is not float and format is not int:
		last_error = "The save file is damaged."
		return {}
	if content.get("sections") is not Dictionary:
		last_error = "The save file is damaged."
		return {}
	return {"format": int(format), "sections": content["sections"]}


func _load_file(path: String) -> Error:
	if not FileAccess.file_exists(path):
		last_error = "The save file is missing."
		return ERR_FILE_NOT_FOUND
	var content: Dictionary = _read_sections(path)
	if content.is_empty():
		return ERR_FILE_CORRUPT
	if content["format"] > FORMAT_VERSION:
		last_error = "This save was made with a newer version of the game."
		return ERR_FILE_UNRECOGNIZED
	var stored: Dictionary = content["sections"]
	var loaded: Dictionary[StringName, Dictionary] = {}
	var unknown: Dictionary = {}
	for key: String in stored:
		if not _sections.has(StringName(key)):
			unknown[key] = stored[key]
	for id: StringName in _sections:
		if not stored.has(String(id)):
			loaded[id] = _sections[id].defaults.duplicate(true)
			continue
		var result: Error = _read_section(id, stored[String(id)], loaded)
		if result != OK:
			return result
	_data = loaded
	_unknown_sections = unknown
	return OK


func _read_section(id: StringName, stored: Variant, loaded: Dictionary[StringName, Dictionary]) -> Error:
	var section: Section = _sections[id]
	var wrapper: Dictionary = stored if stored is Dictionary else {}
	var stored_version: Variant = wrapper.get("version")
	if wrapper.get("data") is not Dictionary or (stored_version is not float and stored_version is not int):
		last_error = "The save section '%s' is damaged." % id
		return ERR_FILE_CORRUPT
	var version: int = int(stored_version)
	var data: Dictionary = wrapper["data"]
	if version > section.version:
		last_error = "The save section '%s' was made with a newer version." % id
		return ERR_FILE_UNRECOGNIZED
	if version < section.version:
		var migrated: Variant = section.migrate.call(version, data) if section.migrate.is_valid() else null
		if migrated is not Dictionary:
			last_error = "The save section '%s' could not be upgraded from version %d." % [id, version]
			return ERR_FILE_UNRECOGNIZED
		data = migrated
	loaded[id] = _match_defaults(section.defaults, data)
	return OK


## JSON has no integers and players can edit files. Known keys get the type of their default
## value back; values of the wrong type fall back to the default. Other keys are kept.
func _match_defaults(defaults: Dictionary, data: Dictionary) -> Dictionary:
	var result: Dictionary = data.duplicate(true)
	for key: Variant in defaults:
		var expected: Variant = defaults[key]
		if not data.has(key):
			result[key] = _copy(expected)
			continue
		var value: Variant = data[key]
		if expected is Dictionary and value is Dictionary:
			result[key] = _match_defaults(expected, value)
		elif expected is int and value is float:
			result[key] = int(value)
		elif expected is float and value is int:
			result[key] = float(value)
		elif expected is StringName and value is String:
			result[key] = StringName(str(value))
		elif expected != null and typeof(expected) != typeof(value):
			BFLog.warn(&"save", "Save value '%s' has the wrong type. The default is used." % key)
			result[key] = _copy(expected)
	return result


static func _copy(value: Variant) -> Variant:
	if value is Dictionary:
		return (value as Dictionary).duplicate(true)
	if value is Array:
		return (value as Array).duplicate(true)
	return value


## All sections by id, for reading.
func get_all() -> Dictionary[StringName, Dictionary]:
	return _data


## Date of a save for menus, or an empty text.
func get_saved_at(slot: int) -> String:
	if not FileAccess.file_exists(_slot_path(slot)):
		return ""
	return Time.get_datetime_string_from_unix_time(int(FileAccess.get_modified_time(_slot_path(slot))), true).left(16)
