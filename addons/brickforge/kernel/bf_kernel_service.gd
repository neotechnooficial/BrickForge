class_name BFKernelService
extends Node
## Boots BrickForge: reads the config, connects the services and loads modules. Autoload: BFKernel.

var api: BFApi
var is_booted: bool = false
## Module id -> reasons why it did not load.
var module_errors: Dictionary[StringName, PackedStringArray] = {}

var _modules: Dictionary[StringName, BFModule] = {}


func _ready() -> void:
	var config: BFGameConfig = BFGameConfig.load_or_default()
	setup(
		get_node(^"/root/BFEvents") as BFEventBus,
		get_node(^"/root/BFRegistry") as BFRegistryService,
		get_node(^"/root/BFSave") as BFSaveService,
		get_node(^"/root/BFPlayers") as BFPlayersService,
		get_node(^"/root/BFCamera") as BFCameraService,
		get_node(^"/root/BFFlow") as BFFlowService,
		get_node(^"/root/BFTime") as BFTimeService,
		config,
	)
	boot(BFModuleResolver.discover_all())
	if BFSelfCheck.is_wanted():
		add_child(BFSelfCheck.new())


## Connects the services. Separate from [method boot] so tests can use their own instances.
func setup(
	events: BFEventBus,
	registry: BFRegistryService,
	save: BFSaveService,
	players: BFPlayersService,
	camera: BFCameraService,
	flow: BFFlowService,
	time: BFTimeService,
	config: BFGameConfig,
) -> void:
	events.declare(&"module_loaded", {&"id": TYPE_STRING_NAME, &"version": TYPE_STRING})
	events.declare(&"kernel_booted", {&"modules": TYPE_ARRAY})
	save.setup(events)
	players.setup(events)
	camera.setup(events)
	time.setup(events)
	flow.setup(events, time)
	save.slot_count = config.save_slot_count
	players.max_players = config.max_players
	BFInputBindings.project_keys = config.default_keys
	BFInputBindings.project_buttons = config.default_buttons
	api = BFApi.new(events, registry, save, players, camera, flow, time, config)
	api.host = self


func boot(manifests: Array[BFModuleManifest]) -> void:
	BF.api = api
	BFLog.info(&"kernel", "BrickForge API %s is starting." % BFApi.BF_API_VERSION)
	var enabled: Array[BFModuleManifest] = manifests.filter(api.config.is_module_enabled)
	var resolved: BFModuleResolver = BFModuleResolver.resolve(enabled, BFApi.BF_API_VERSION)
	module_errors = resolved.errors
	for manifest: BFModuleManifest in resolved.order:
		_load_module(manifest)
	for id: StringName in module_errors:
		BFLog.error(&"kernel", "Module '%s' did not load: %s" % [id, " ".join(module_errors[id])])
	api.content.scan(api.config.content_root)
	BFTranslations.load_all(api.config)
	for module: BFModule in _modules.values():
		module._start(api)
	is_booted = true
	api.events.emit(&"kernel_booted", {&"modules": _modules.keys()})
	BFLog.info(&"kernel", "Ready with %d module(s)." % _modules.size())


func get_module(id: StringName) -> BFModule:
	return _modules.get(id)


func get_loaded_modules() -> Array[StringName]:
	return _modules.keys()


func _load_module(manifest: BFModuleManifest) -> void:
	# A dependency can pass the resolver and still fail here, for example with a script error.
	for needed: StringName in manifest.depends:
		if not _modules.has(needed):
			module_errors[manifest.id] = PackedStringArray(["Needs module '%s', which failed to load." % needed])
			return
	var script: GDScript = load(manifest.folder.path_join(manifest.entry)) as GDScript
	if script == null or not script.can_instantiate():
		module_errors[manifest.id] = PackedStringArray(["The entry script has errors."])
		return
	var instance: Object = script.new()
	if instance is not BFModule:
		module_errors[manifest.id] = PackedStringArray(["The entry script must extend BFModule."])
		if instance is Node:
			instance.free()
		return
	var module: BFModule = instance
	module.manifest = manifest
	module._register(api)
	_modules[manifest.id] = module
	BFLog.info(&"kernel", "Loaded module '%s' %s." % [manifest.id, manifest.version])
	api.events.emit(&"module_loaded", {&"id": manifest.id, &"version": manifest.version})
