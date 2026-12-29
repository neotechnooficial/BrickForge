extends GutTest
## GUT only prints a warning when a test script has errors. This test makes such errors fail the run.

const ROOTS: PackedStringArray = ["res://addons/brickforge", "res://modules", "res://game", "res://tests"]


func test_every_script_compiles() -> void:
	var paths: PackedStringArray = PackedStringArray()
	for root: String in ROOTS:
		_collect(root, paths)
	assert_gt(paths.size(), 30)
	for path: String in paths:
		var script: GDScript = load(path) as GDScript
		assert_true(script != null and script.can_instantiate(), path)


func _collect(folder: String, paths: PackedStringArray) -> void:
	for file: String in DirAccess.get_files_at(folder):
		if file.get_extension() == "gd":
			paths.append(folder.path_join(file))
	for child: String in DirAccess.get_directories_at(folder):
		_collect(folder.path_join(child), paths)
