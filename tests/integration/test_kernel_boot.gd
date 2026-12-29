extends GutTest
## Boots the real autoloads and separate kernels with fixture modules.

const FIXTURES: String = "res://tests/fixtures/modules"


func _new_kernel(config: BFGameConfig) -> BFKernelService:
	# Not added to the tree: _ready() would boot it with the project config.
	var kernel: BFKernelService = autofree(BFKernelService.new())
	kernel.setup(
		autofree(BFEventBus.new()) as BFEventBus, autofree(BFRegistryService.new()) as BFRegistryService,
		autofree(BFSaveService.new()) as BFSaveService, autofree(BFPlayersService.new()) as BFPlayersService,
		autofree(BFCameraService.new()) as BFCameraService, autofree(BFFlowService.new()) as BFFlowService,
		autofree(BFTimeService.new()) as BFTimeService, config)
	return kernel


func after_each() -> void:
	BF.api = (BFKernel as BFKernelService).api


func test_project_boots_and_hello_module_logs() -> void:
	var kernel: BFKernelService = BFKernel
	assert_true(kernel.is_booted)
	assert_true(kernel.module_errors.is_empty(), str(kernel.module_errors))
	assert_not_null(kernel.get_module(&"example.hello"))
	assert_true(BFLog.contains("Hello from a module!"))


func test_project_modules_are_off_until_enabled() -> void:
	var kernel: BFKernelService = _new_kernel(BFGameConfig.new())
	kernel.boot(BFModuleResolver.discover(FIXTURES, false))
	assert_true(kernel.get_loaded_modules().is_empty())


func test_dependencies_settings_and_broken_modules() -> void:
	var config: BFGameConfig = BFGameConfig.new()
	config.enabled_modules = [&"fixture.a_user", &"fixture.base", &"fixture.not_a_module", &"fixture.needs_broken"]
	var kernel: BFKernelService = _new_kernel(config)
	kernel.boot(BFModuleResolver.discover(FIXTURES, false))
	assert_eq(kernel.get_loaded_modules(), [&"fixture.base", &"fixture.a_user"] as Array[StringName])
	assert_eq(kernel.api.registry.get_entry(&"abilities", &"fixture.seen"), "base was ready")
	assert_true(kernel.module_errors.has(&"fixture.not_a_module"))
	assert_true(kernel.module_errors.has(&"fixture.needs_broken"))
	assert_push_error_count(2)


func test_project_settings_replace_module_defaults() -> void:
	var config: BFGameConfig = BFGameConfig.new()
	config.enabled_modules = [&"example.hello"]
	var settings: ExampleHelloSettings = ExampleHelloSettings.new()
	settings.greeting = "Custom greeting"
	config.module_settings[&"example.hello"] = settings
	var kernel: BFKernelService = _new_kernel(config)
	kernel.boot(BFModuleResolver.discover_all())
	assert_true(BFLog.contains("Custom greeting"))


func test_flow_loads_a_scene() -> void:
	var flow: BFFlowService = BFFlow
	var events: BFEventBus = BFEvents
	var seen: Array[Dictionary] = []
	var listener: Callable = func(event: BFEvent) -> void: seen.append(event.data)
	events.subscribe(&"scene_changed", listener)
	assert_eq(flow.go_to("res://addons/brickforge/runtime/title.tscn", BFFlowService.State.TITLE, {"test": true}), OK)
	assert_true(get_tree().paused, "paused while loading")
	assert_eq(flow.go_to("res://addons/brickforge/runtime/title.tscn", BFFlowService.State.HUB), ERR_BUSY)
	await wait_until(func() -> bool: return not seen.is_empty(), 5.0)
	events.unsubscribe(&"scene_changed", listener)
	assert_eq(seen.size(), 1)
	assert_eq(flow.state, BFFlowService.State.TITLE)
	assert_false(get_tree().paused)
	assert_eq(get_tree().current_scene.name, &"Title")
	get_tree().unload_current_scene()


func test_flow_can_be_cancelled_and_reports_missing_scenes() -> void:
	var flow: BFFlowService = BFFlow
	var events: BFEventBus = BFEvents
	var stop: Callable = func(event: BFEvent) -> void: event.cancel()
	events.subscribe(&"scene_change_requested", stop)
	assert_eq(flow.go_to("res://addons/brickforge/runtime/title.tscn", BFFlowService.State.HUB), ERR_SKIP)
	events.unsubscribe(&"scene_change_requested", stop)
	assert_eq(flow.go_to("res://missing.tscn", BFFlowService.State.HUB), ERR_FILE_NOT_FOUND)
	assert_push_error("Scene not found")
	assert_false(flow.is_loading())
