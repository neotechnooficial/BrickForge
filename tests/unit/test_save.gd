extends GutTest

const DIRECTORY: String = "user://test_saves"
const MAIN: String = DIRECTORY + "/slot_0.json"

var _save: BFSaveService


func before_each() -> void:
	_clean()
	_save = _service()
	_save.register_section(&"studs", 1, {"total": 0, "ratio": 0.5, "names": [], "nested": {"level": 1}})
	_save.new_game(0)


func after_all() -> void:
	_clean()


func _clean() -> void:
	for file: String in DirAccess.get_files_at(DIRECTORY) if DirAccess.dir_exists_absolute(DIRECTORY) else PackedStringArray():
		DirAccess.remove_absolute(DIRECTORY.path_join(file))


func _service() -> BFSaveService:
	var service: BFSaveService = autofree(BFSaveService.new())
	service.directory = DIRECTORY
	return service


func _write(text: String, path: String = MAIN) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func test_round_trip_keeps_types() -> void:
	_save.get_section(&"studs")["total"] = 1230
	_save.get_section(&"studs")["nested"]["level"] = 7
	assert_eq(_save.save_game(), OK)
	_save.new_game(0)
	assert_eq(_save.get_section(&"studs")["total"], 0)
	assert_eq(_save.load_game(0), OK)
	assert_eq(_save.get_section(&"studs")["total"], 1230)
	assert_typeof(_save.get_section(&"studs")["total"], TYPE_INT)
	assert_eq(_save.get_section(&"studs")["nested"]["level"], 7)


func test_new_game_does_not_share_defaults() -> void:
	(_save.get_section(&"studs")["names"] as Array).append("x")
	_save.new_game(0)
	assert_eq(_save.get_section(&"studs")["names"], [])


func test_migration() -> void:
	_save.get_section(&"studs")["total"] = 5
	_save.save_game()
	var newer: BFSaveService = _service()
	newer.register_section(&"studs", 2, {"coins": 0}, func(from: int, data: Dictionary) -> Dictionary:
		assert_eq(from, 1)
		return {"coins": data["total"] * 2})
	assert_eq(newer.load_game(0), OK)
	assert_eq(newer.get_section(&"studs")["coins"], 10)


func test_failed_load_keeps_the_running_game() -> void:
	_save.save_game()
	_save.get_section(&"studs")["total"] = 99
	for text: String in ["", "{", "[]", "{}", '{"format":1,"sections":[]}', '{"format":1,"sections":{"studs":5}}', '{"format":"x","sections":{}}']:
		_write(text)
		assert_ne(_save.load_game(0), OK, text)
		assert_ne(_save.last_error, "", text)
		assert_eq(_save.get_section(&"studs")["total"], 99, text)


func test_newer_save_is_refused() -> void:
	_write('{"format":1,"sections":{"studs":{"version":9,"data":{}}}}')
	assert_eq(_save.load_game(0), ERR_FILE_UNRECOGNIZED)
	_write('{"format":99,"sections":{}}')
	assert_eq(_save.load_game(0), ERR_FILE_UNRECOGNIZED)


func test_wrong_types_fall_back_to_defaults() -> void:
	_write('{"format":1,"sections":{"studs":{"version":1,"data":{"total":"hack","ratio":2,"names":{},"nested":3}}}}')
	assert_eq(_save.load_game(0), OK)
	var section: Dictionary = _save.get_section(&"studs")
	assert_eq(section["total"], 0)
	assert_eq(section["ratio"], 2.0)
	assert_eq(section["names"], [])
	assert_eq(section["nested"], {"level": 1})


func test_backup_is_used_and_survives_the_next_save() -> void:
	_save.get_section(&"studs")["total"] = 1
	_save.save_game()
	_save.get_section(&"studs")["total"] = 2
	_save.save_game()
	_write("broken")
	assert_eq(_save.load_game(0), OK)
	assert_eq(_save.get_section(&"studs")["total"], 1)
	_save.save_game()
	_write("broken")
	assert_eq(_save.load_game(0), OK, "the backup was not replaced by the damaged file")


func test_sections_of_disabled_modules_are_kept() -> void:
	_save.register_section(&"extra", 1, {"value": 3})
	_save.save_game()
	var without_extra: BFSaveService = _service()
	without_extra.register_section(&"studs", 1, {"total": 0})
	without_extra.load_game(0)
	without_extra.save_game()
	_save.get_section(&"extra")["value"] = 0
	assert_eq(_save.load_game(0), OK)
	assert_eq(_save.get_section(&"extra")["value"], 3)


func test_slots() -> void:
	assert_eq(_save.new_game(99), ERR_INVALID_PARAMETER)
	assert_eq(_save.load_game(1), ERR_FILE_NOT_FOUND)
	_save.save_game()
	assert_true(_save.has_slot(0))
	assert_eq(_save.delete_slot(0), OK)
	assert_false(_save.has_slot(0))
