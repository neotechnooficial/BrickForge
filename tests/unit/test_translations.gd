extends GutTest
## Translation files and the list of texts.

const ROOT: String = "user://test_translations"

var _config: BFGameConfig


func before_each() -> void:
	BF.api = (BFKernel as BFKernelService).api
	_config = BFGameConfig.new()
	_config.content_root = ROOT


func after_each() -> void:
	TranslationServer.set_locale("en")
	DirAccess.make_dir_recursive_absolute(ROOT + "/translations")
	for file: String in DirAccess.get_files_at(ROOT + "/translations"):
		DirAccess.remove_absolute(ROOT + "/translations/" + file)
	DirAccess.remove_absolute(ROOT + "/translations")
	DirAccess.remove_absolute(ROOT)


func test_round_trip_and_use() -> void:
	assert_eq(BFTranslations.save_texts(_config, "de", {"Zz Play": "Spielen", "Zz Empty": ""} as Dictionary[String, String]), OK)
	assert_eq(BFTranslations.get_locales(_config), PackedStringArray(["de"]))
	assert_eq(BFTranslations.load_all(_config), PackedStringArray(["de"]))
	TranslationServer.set_locale("de")
	assert_eq(tr("Zz Play"), "Spielen")
	assert_eq(tr("Zz Empty"), "Zz Empty", "missing texts stay as they are")


func test_broken_files_are_harmless() -> void:
	DirAccess.make_dir_recursive_absolute(ROOT + "/translations")
	for text: String in ["{", "[1, 2]", '{"a": 5, "b": {"c": "d"}, "e": "f"}']:
		var file: FileAccess = FileAccess.open(ROOT + "/translations/fr.json", FileAccess.WRITE)
		file.store_string(text)
		file.close()
		var texts: Dictionary[String, String] = BFTranslations.load_texts(_config, "fr")
		assert_eq(texts.size(), 1 if text.length() > 10 else 0)


func test_collects_what_players_read() -> void:
	var texts: PackedStringArray = BFTranslations.collect(BF.api)
	for wanted: String in ["Resume", "Options", "Minikit"]:
		assert_has(texts, wanted)
	assert_does_not_have(texts, "{boss.name}", "pure data is no text")


func test_export_preset_is_complete_and_kept() -> void:
	DirAccess.make_dir_recursive_absolute(ROOT)
	var path: String = ROOT + "/presets.cfg"
	assert_eq(BFExporter.prepare_preset("Windows", path), OK)
	var file: ConfigFile = ConfigFile.new()
	file.load(path)
	assert_string_contains(str(file.get_value("preset.0", "include_filter")), "*.json")
	assert_string_contains(str(file.get_value("preset.0", "exclude_filter")), "tests/*")
	file.set_value("preset.0", "include_filter", "*.txt")
	file.set_value("preset.0.options", "application/product_name", "Mine")
	file.save(path)
	BFExporter.prepare_preset("Linux", path)
	BFExporter.prepare_preset("Windows", path)
	file.load(path)
	assert_true(file.has_section("preset.1"))
	assert_false(file.has_section("preset.2"))
	assert_eq(file.get_value("preset.0.options", "application/product_name"), "Mine")
	assert_string_contains(str(file.get_value("preset.0", "include_filter")), "*.txt,*.json")
	assert_eq(BFExporter.get_file_name("Brick Heroes: The Lost Crown", "Windows"), "Brick Heroes - The Lost Crown.exe")
	assert_eq(BFExporter.get_file_name("../../evil", "Windows").contains("/"), false)
	DirAccess.remove_absolute(path)
