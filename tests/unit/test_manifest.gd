extends GutTest

const FOLDER: String = "res://modules/example.hello"


func _manifest(changes: Dictionary, folder: String = FOLDER) -> BFModuleManifest:
	var data: Dictionary = {
		"id": "example.hello", "name": "Hello", "version": "1.0.0",
		"api_version": "^1.0", "entry": "module.gd",
	}
	data.merge(changes, true)
	return BFModuleManifest.from_text(JSON.stringify(data), folder)


func test_valid_manifest() -> void:
	var manifest: BFModuleManifest = _manifest({"depends": ["core.a", "core.b@^1.2"]})
	assert_true(manifest.is_valid(), str(manifest.errors))
	assert_eq(manifest.depends[&"core.a"], "*")
	assert_eq(manifest.depends[&"core.b"], "^1.2")


func test_invalid_values_are_reported() -> void:
	for changes: Dictionary in [
		{"id": "Bad Id"}, {"id": "other.name"}, {"id": 5}, {"version": "x"}, {"api_version": "x"},
		{"depends": "core.a"}, {"depends": [1]}, {"depends": ["core.a@x"]}, {"entry": ""}, {"entry": "missing.gd"},
	]:
		assert_false(_manifest(changes).is_valid(), str(changes))


func test_paths_cannot_leave_the_module() -> void:
	for path: String in ["../example.hello/module.gd", "res://game/main.gd", "/etc/x.gd", "a\\..\\b.gd", "user://x.gd"]:
		var manifest: BFModuleManifest = _manifest({"entry": path})
		assert_false(manifest.is_valid(), path)
		assert_eq(manifest.entry, "", path)


func test_broken_json() -> void:
	for text: String in ["", "{", "[]", "5"]:
		assert_false(BFModuleManifest.from_text(text, FOLDER).is_valid(), text)
