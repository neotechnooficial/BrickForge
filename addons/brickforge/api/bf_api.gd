@tool
class_name BFApi
extends RefCounted
## The public Module API. Modules receive it in [method BFModule._register].

const BF_API_VERSION: String = "1.4.1"

var events: BFEventBus
var registry: BFRegistryService
var save: BFSaveService
var players: BFPlayersService
## Adds actions to the controls.
var input: BFInputApi
var camera: BFCameraService
var flow: BFFlowService
var time: BFTimeService
var services: BFServices = BFServices.new()
var hud: BFHudApi
var logic: BFLogicApi
var characters: BFCharactersApi = BFCharactersApi.new()
var objects: BFObjectsApi
## Resources of this project and its modules, by category and id.
var content: BFContent = BFContent.new()
var config: BFGameConfig
## Parent for nodes that live as long as the game.
var host: Node


func _init(
	event_bus: BFEventBus,
	content_registry: BFRegistryService,
	save_service: BFSaveService,
	players_service: BFPlayersService,
	camera_service: BFCameraService,
	flow_service: BFFlowService,
	time_service: BFTimeService,
	game_config: BFGameConfig,
) -> void:
	events = event_bus
	registry = content_registry
	save = save_service
	players = players_service
	input = BFInputApi.new(players)
	camera = camera_service
	flow = flow_service
	time = time_service
	config = game_config
	hud = BFHudApi.new(registry)
	objects = BFObjectsApi.new(registry)
	logic = BFLogicApi.new(registry)


## Settings chosen in this project, or the defaults shipped by the module.
## Returns null when the module has no "settings_schema".
func get_module_settings(module: BFModule) -> Resource:
	var project_settings: Resource = config.module_settings.get(module.manifest.id)
	if project_settings != null:
		return project_settings
	if module.manifest.settings_schema.is_empty():
		return null
	var defaults: Resource = load(module.path(module.manifest.settings_schema)) as Resource
	return defaults.duplicate(true) if defaults != null else null
