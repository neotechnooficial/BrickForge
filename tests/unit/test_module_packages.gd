extends GutTest
## Scanner, installer, lock file, library and wizard.

const ROOT: String = "user://test_packages"

var _packages: BFModulePackages


func before_each() -> void:
	BF.api = (BFKernel as BFKernelService).api
	_clean()
	_packages = BFModulePackages.new()
	_packages.root = ROOT + "/modules"
	_packages.staging = ROOT + "/staging"
	_packages.backups = ROOT + "/backups"
	_packages.library = ROOT + "/library"


func after_each() -> void:
	_clean()


func _clean() -> void:
	DirAccess.make_dir_recursive_absolute(ROOT)
	BFModulePackages._delete_folder(ROOT, "user:/")
	BFModulePackages._delete_tree(ROOT)


func _write(path: String, text: String) -> void:
	assert_eq(BFModulePackages._write(ROOT.path_join(path), text.to_utf8_buffer()), "")


func _source(code: String = "@tool\nextends BFModule\n", version: String = "1.0.0") -> String:
	_write("source/any/module.json", '{"id": "me.thing", "name": "Thing", "version": "%s", "api_version": "^1.0", "entry": "module.gd"}' % version)
	_write("source/any/module.gd", code)
	_write("source/any/data/note.txt", "hello")
	return ROOT + "/source/any"


func _zip(files: Dictionary[String, String]) -> String:
	var packer: ZIPPacker = ZIPPacker.new()
	DirAccess.make_dir_recursive_absolute(ROOT)
	packer.open(ROOT + "/test.zip")
	for name: String in files:
		packer.start_file(name)
		packer.write_file(files[name].to_utf8_buffer())
		packer.close_file()
	packer.close()
	return ROOT + "/test.zip"


func test_scanner_finds_sensitive_calls() -> void:
	var cases: Dictionary[String, String] = {
		"OS.execute(\"x\", [])": "Starts or stops programs", "var a := HTTPRequest.new()": "Uses the network", "DirAccess.remove_absolute(p)": "Deletes or moves files",
		"DirAccess.open(p).remove(\"a\")": "Deletes or moves files", "ProjectSettings.set_setting(\"a\", 1)": "Changes project settings", "ProjectSettings.load_resource_pack(p)": "Loads packages or native code",
		"var e := Expression.new()": "Runs text as code", "FileAccess.open(path, FileAccess.READ)": "Opens files at places it chooses itself", "FileAccess.open(\"C:/x\", 1)": "Opens files at places it chooses itself",
		"OS . shell_open(\"x\")": "Starts or stops programs", "script/source = \"extends Node\"": "Contains a script inside a resource",
	}
	for code: String in cases:
		var kinds: Array = BFModuleScanner.scan_text(code, "a.gd").map(func(entry: Dictionary) -> String: return entry["kind"])
		assert_has(kinds, cases[code], code)
	for code: String in ["# OS.execute(1)", "FileAccess.open(\"user://a.txt\", FileAccess.WRITE)", "list.remove_at(0)", "costs.execute_all()"]:
		assert_eq(BFModuleScanner.scan_text(code, "a.gd"), [] as Array[Dictionary], code)


func test_install_backup_and_lock() -> void:
	var package: BFModulePackages.Package = _packages.inspect_folder(_source("@tool\nextends BFModule\n# x\nfunc f() -> void:\n\tOS.kill(1)\n"))
	assert_eq(package.error, "")
	assert_eq(package.findings.size(), 1)
	assert_string_contains(BFModulesPage.describe_package(package), "Starts or stops programs (module.gd:5)")
	assert_eq(_packages.install(package), "")
	var manifest: BFModuleManifest = BFModuleManifest.from_folder(ROOT + "/modules/me.thing")
	assert_true(manifest.is_valid(), str(manifest.errors))
	assert_eq(_packages.get_lock_state(manifest), "same")
	assert_eq(str((_packages.read_lock()["me.thing"] as Dictionary)["sha256"]).length(), 64)
	# Other line ends are the same file, other words are not.
	_write("modules/me.thing/data/note.txt", "hello\r\n")
	assert_eq(_packages.get_lock_state(manifest), "changed")
	assert_eq(_packages.accept_changes(manifest), "")
	_write("modules/me.thing/data/note.txt", "hello\n")
	assert_eq(_packages.get_lock_state(manifest), "same")
	_write("modules/me.thing/extra.gd", "extends Node")
	assert_eq(_packages.get_lock_state(manifest), "changed", "new files count too")
	# A new version replaces the old one, which is kept.
	package = _packages.inspect_folder(_source("@tool\nextends BFModule\n", "1.1.0"))
	assert_eq(package.replaces, "1.0.0")
	assert_eq(_packages.install(package), "")
	assert_false(FileAccess.file_exists(ROOT + "/modules/me.thing/extra.gd"))
	var kept: PackedStringArray = DirAccess.get_directories_at(ROOT + "/backups")
	assert_eq(kept.size(), 1)
	assert_true(FileAccess.file_exists(ROOT + "/backups/%s/extra.gd" % kept[0]))


func test_files_that_change_during_the_question_are_refused() -> void:
	var package: BFModulePackages.Package = _packages.inspect_folder(_source())
	_write("staging/me.thing/module.gd", "extends Node")
	assert_string_contains(_packages.install(package), "changed")
	assert_false(DirAccess.dir_exists_absolute(ROOT + "/modules/me.thing"))


func test_zip_round_trip_and_library() -> void:
	assert_eq(_packages.install(_packages.inspect_folder(_source())), "")
	var manifest: BFModuleManifest = BFModuleManifest.from_folder(ROOT + "/modules/me.thing")
	assert_eq(_packages.add_to_library(manifest), "")
	assert_eq(_packages.list_library(), PackedStringArray(["me.thing-1.0.0.zip"]))
	var package: BFModulePackages.Package = _packages.inspect_zip(ROOT + "/library/me.thing-1.0.0.zip")
	assert_eq(package.error, "")
	assert_eq(package.sha256, BFModulePackages.hash_folder(manifest.folder))
	assert_false(BFModulePackages.get_library_folder().begins_with("user://"), "all projects share the library")


func test_bad_packages_are_refused() -> void:
	var good: String = '{"id": "me.thing", "name": "T", "version": "1.0.0", "api_version": "^1.0", "entry": "module.gd"}'
	var cases: Array[Dictionary] = [
		{"module.json": good, "../evil.gd": "x"}, {"module.json": good, "/evil.gd": "x"}, {"module.json": good, "a\\..\\evil.gd": "x"},
		{"a/module.json": good, "b/evil.gd": "x"}, {"a/module.json": good, "b/module.json": good}, {"readme.txt": "no module"},
		{"module.json": good.replace("me.thing", "../../x")}, {"module.json": good.replace("me.thing", "core.combat"), "module.gd": "extends BFModule"},
		{"module.json": good}, {"module.json": good.replace("module.gd", "../module.gd"), "module.gd": "extends BFModule"},
	]
	for files: Dictionary in cases:
		var typed: Dictionary[String, String] = {}
		typed.assign(files)
		var package: BFModulePackages.Package = _packages.inspect_zip(_zip(typed))
		assert_ne(package.error, "", str(files.keys()))
		assert_ne(_packages.install(package), "")
	assert_false(DirAccess.dir_exists_absolute(ROOT + "/modules"))
	assert_false(FileAccess.file_exists("user://evil.gd"))


func test_wizard_creates_a_module_that_compiles() -> void:
	for options: PackedStringArray in [PackedStringArray(), PackedStringArray(["widget", "editor"])]:
		var name: String = "Big \"Bang\" %d" % options.size()
		assert_eq(BFModuleWizard.create("Test Er", name, options, _packages.root), "")
		var folder: String = _packages.root.path_join(BFModuleWizard.make_id("Test Er", name))
		var manifest: BFModuleManifest = BFModuleManifest.from_folder(folder)
		assert_true(manifest.is_valid(), str(manifest.errors))
		assert_eq(manifest.display_name, name)
		assert_eq(FileAccess.file_exists(folder + "/hud/%s_widget.gd" % BFEditorUI.to_id(name)), options.size() == 2)
		assert_ne(BFModuleWizard.create("Test Er", name, options, _packages.root), "", "nothing is overwritten")
		for file: String in BFModuleScanner.list_files(folder):
			assert_false(FileAccess.get_file_as_string(folder.path_join(file)).contains("<<"), file)
