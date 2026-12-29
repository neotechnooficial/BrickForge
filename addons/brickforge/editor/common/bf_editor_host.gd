@tool
class_name BFEditorHost
extends SubViewport
## A kernel for the editor. Modules register their content here, so palettes show what is really available.
## It lives in its own hidden viewport and never plays a game.

static var instance: BFEditorHost

var api: BFApi
var errors: Dictionary[StringName, PackedStringArray] = {}
var extensions: Array[BFEditorExtension] = []
var _manifests: Array[BFModuleManifest] = []


func _init() -> void:
	name = "BFEditorHost"
	size = Vector2i(2, 2)
	own_world_3d = true
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	process_mode = Node.PROCESS_MODE_DISABLED


## The API used by editor pages. In a running game this is the game's own API.
static func get_api() -> BFApi:
	return BF.api


## Loads all enabled modules again, for example after a module was switched on.
func boot(config: BFGameConfig = BFGameConfig.load_or_default()) -> void:
	instance = self
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	errors.clear()
	extensions.clear()
	var events: BFEventBus = _add(BFEventBus.new()) as BFEventBus
	var registry: BFRegistryService = _add(BFRegistryService.new()) as BFRegistryService
	var save: BFSaveService = _add(BFSaveService.new()) as BFSaveService
	var players: BFPlayersService = _add(BFPlayersService.new()) as BFPlayersService
	var camera: BFCameraService = _add(BFCameraService.new()) as BFCameraService
	var time: BFTimeService = _add(BFTimeService.new()) as BFTimeService
	var flow: BFFlowService = _add(BFFlowService.new()) as BFFlowService
	save.setup(events)
	players.setup(events)
	camera.setup(events)
	time.setup(events)
	flow.setup(events, time)
	api = BFApi.new(events, registry, save, players, camera, flow, time, config)
	api.host = _add(Node.new())
	BF.api = api
	var resolved: BFModuleResolver = BFModuleResolver.resolve(BFModuleResolver.discover_all().filter(config.is_module_enabled), BFApi.BF_API_VERSION)
	errors = resolved.errors
	_manifests = resolved.order
	for manifest: BFModuleManifest in _manifests:
		_register(manifest)
	api.content.scan(config.content_root)


func _add(node: Node) -> Node:
	add_child(node)
	return node


func _register(manifest: BFModuleManifest) -> void:
	var script: GDScript = load(manifest.folder.path_join(manifest.entry)) as GDScript
	var module: BFModule = script.new() as BFModule if script != null and script.can_instantiate() else null
	if module == null:
		errors[manifest.id] = PackedStringArray(["The entry script has errors, or '@tool' is missing in its first line."])
		return
	module.manifest = manifest
	module._register(api)
	if manifest.editor_entry.is_empty():
		return
	var extension_script: GDScript = load(manifest.folder.path_join(manifest.editor_entry)) as GDScript
	var extension: BFEditorExtension = extension_script.new() as BFEditorExtension if extension_script != null and extension_script.can_instantiate() else null
	if extension == null:
		errors[manifest.id] = PackedStringArray(["The editor script has errors."])
		return
	extension.manifest = manifest
	extension._register(api)
	extensions.append(extension)


## Reads the content folder again after something was saved.
func refresh_content() -> void:
	api.content.rescan(api.config.content_root)
