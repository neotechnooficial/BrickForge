extends GutTest
## The Module Manager as a page.

const CONFIG: String = "user://test_modules_config.tres"
const ROOT: String = "user://test_modules_page"

var _page: BFModulesPage


func before_each() -> void:
	BF.api = (BFKernel as BFKernelService).api
	_page = BFModulesPage.new()
	_page.config_path = CONFIG
	_page.packages.root = ROOT + "/modules"
	add_child_autofree(_page)


func after_each() -> void:
	DirAccess.remove_absolute(CONFIG)
	BFModulePackages._delete_tree(ROOT)


func _find(id: StringName) -> BFModuleManifest:
	for item: TreeItem in _page._tree.get_root().get_children():
		if (item.get_metadata(0) as BFModuleManifest).id == id:
			return item.get_metadata(0)
	return null


func test_create_enable_and_undo() -> void:
	_page.create_module("me", "Page Test", PackedStringArray())
	var manifest: BFModuleManifest = _find(&"me.page_test")
	assert_not_null(manifest)
	_page.set_module_enabled(manifest, true)
	assert_has(_page._config.enabled_modules, &"me.page_test")
	_page.history.undo()
	assert_does_not_have(_page._config.enabled_modules, &"me.page_test")
	_page.show_module(manifest)
	assert_gt(_page._details.get_child_count(), 4)
	await get_tree().process_frame


func test_settings_of_a_module() -> void:
	var manifest: BFModuleManifest = BFModuleManifest.from_folder("res://modules/example.hello")
	_page.change_setting(manifest, &"greeting", "Hi")
	assert_eq((_page.get_settings(manifest) as ExampleHelloSettings).greeting, "Hi")
	assert_true(FileAccess.file_exists(CONFIG))
	_page.history.undo()
	assert_eq((_page.get_settings(manifest) as ExampleHelloSettings).greeting, "Hello from a module!")
	_page.change_setting(manifest, &"greeting", "Ho")
	_page.reset_settings(manifest)
	assert_false(_page._config.module_settings.has(&"example.hello"))
	await get_tree().process_frame
