extends GutTest
## Installs every page of docs/modding/examples as a module and loads it. Broken documentation fails here.

const DOCS: String = "res://docs/modding/examples"
const ROOT: String = "user://test_doc_examples"


func after_each() -> void:
	BF.api = (BFKernel as BFKernelService).api
	BFModulePackages._delete_tree(ROOT)


## Returns the module id. Blocks begin with a line such as "# file: module.gd".
func _install(page: String) -> StringName:
	var id: String = "me." + page.get_basename().substr(3).replace("-", "_")
	var files: Dictionary[String, String] = {"module.json": JSON.stringify({"id": id, "name": id, "version": "1.0.0", "api_version": "^1.0", "entry": "module.gd"})}
	for block: String in FileAccess.get_file_as_string(DOCS.path_join(page)).replace("\r\n", "\n").split("\n```"):
		var first: int = block.find("file: ")
		if first < 0 or first > 14:
			continue
		var end: int = block.find("\n", first)
		files[block.substr(first + 6, end - first - 6).strip_edges()] = block.substr(end + 1)
	for file: String in files:
		assert_eq(BFModulePackages._write(ROOT.path_join(id).path_join(file), files[file].to_utf8_buffer()), "")
	# Loaded one by one, so an error names its file.
	for file: String in files:
		if file.ends_with(".gd"):
			var script: GDScript = load(ROOT.path_join(id).path_join(file))
			assert_true(script != null and script.can_instantiate(), "%s: %s compiles" % [page, file])
	return StringName(id)


func test_every_page_is_a_module_that_loads() -> void:
	var config: BFGameConfig = BFGameConfig.new()
	config.content_root = ROOT + "/none"
	for page: String in DirAccess.get_files_at(DOCS):
		if page != "README.md" and page.ends_with(".md"):
			config.enabled_modules.append(_install(page))
	assert_eq(config.enabled_modules.size(), 16)
	var kernel: BFKernelService = autofree(BFKernelService.new())
	kernel.setup(
		autofree(BFEventBus.new()) as BFEventBus, autofree(BFRegistryService.new()) as BFRegistryService,
		autofree(BFSaveService.new()) as BFSaveService, autofree(BFPlayersService.new()) as BFPlayersService,
		autofree(BFCameraService.new()) as BFCameraService, autofree(BFFlowService.new()) as BFFlowService,
		autofree(BFTimeService.new()) as BFTimeService, config)
	var manifests: Array[BFModuleManifest] = BFModuleResolver.discover(BFModuleResolver.BUILT_IN_ROOT, true)
	manifests.append_array(BFModuleResolver.discover(ROOT, false))
	kernel.boot(manifests)
	assert_eq(kernel.module_errors.size(), 0, str(kernel.module_errors))
	for id: StringName in config.enabled_modules:
		assert_not_null(kernel.get_module(id), String(id))
	_check_registrations(kernel.api)
	_check_migration(kernel)


func _check_registrations(api: BFApi) -> void:
	for type: StringName in [&"me.gong", &"me.survival"] as Array[StringName]:
		var object: BFLevelObject = api.objects.instantiate(BFObjectData.make(type, "thing", Vector3.ZERO, {}))
		assert_not_null(object, String(type))
		if object != null:
			object.free()
	assert_true(api.registry.has_entry(&"abilities", &"me.shock_clap"))
	assert_not_null(api.input.get_action(&"hook"))
	assert_true(api.registry.has_entry(&"move_modes", &"me.ball"))
	assert_eq((api.services.get_service(&"health_model") as BFHealthModel).get_text(150, 200), "75%")
	assert_true(api.registry.has_entry(&"partner_behaviors", &"me.guard"))
	assert_true(api.registry.has_entry(&"enemy_behaviors", &"me.coward"))
	assert_true(api.registry.has_entry(&"boss_behaviors", &"me.mirror"))
	assert_true(api.registry.has_entry(&"objectives", &"me.stay"))
	assert_true(api.registry.has_entry(&"minigames", &"me.tap"))
	assert_not_null(api.logic.get_type(&"me.dice"))
	assert_true(api.content.has_item(&"extras", &"me.double"), "assets are loaded relative to the module")
	assert_true(api.content.has_item(&"collectible_types", &"me.comic"))
	assert_eq((api.services.get_service(&"movement") as BFMovementController).gravity, 9.0)
	assert_eq((api.services.get_service(&"economy") as BFEconomy).get_multiplier(), 2)
	assert_not_null(api.registry.get_entry(&"menu_screens", &"me.tips"))
	var widget: BFWidget = api.hud.create_widget(&"me.combo")
	assert_not_null(widget)
	if widget != null:
		widget.free()


func _check_migration(kernel: BFKernelService) -> void:
	var diary: BFModule = kernel.get_module(&"me.saving")
	assert_eq(diary.call(&"_migrate", 1, {"finished": ["docks"]}), {"levels": {"docks": 1}})


func test_editor_extension_page() -> void:
	var id: StringName = _install("08-editor-extensions.md")
	var extension: BFEditorExtension = (load(ROOT.path_join(String(id)).path_join("editor_ext.gd")) as GDScript).new()
	extension._register(BF.api)
	assert_eq([extension.pages.size(), extension.solver_rules.size(), extension.project_checks.size()], [1, 1, 1])
	assert_eq((extension.project_checks[0].call() as PackedStringArray).size(), 0)
