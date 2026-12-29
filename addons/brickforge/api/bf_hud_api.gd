@tool
class_name BFHudApi
extends RefCounted
## HUD registration for modules.

## Which layouts are shown: "normal", "vehicle", "boss", "hub", "mini_game" or your own.
var context: StringName = &"normal"

var _registry: BFRegistryService
## Widgets that modules put on the HUD: [BFWidgetData, contexts].
var _extra_widgets: Array[Array] = []
var _sources: Dictionary[StringName, Callable] = {}


func _init(registry: BFRegistryService) -> void:
	_registry = registry


## The root of the scene must have a script that extends [BFWidget].
func register_widget(id: StringName, scene: PackedScene) -> Error:
	return _registry.register(&"hud_widgets", id, scene)


## For widgets that build themselves in code.
func register_widget_script(id: StringName, script: GDScript) -> Error:
	return _registry.register(&"hud_widgets", id, script)


## Puts a widget on the HUD of every project that uses the module. A layout that already has a widget of this type wins,
## so people can move it in the HUD Creator. Empty [param contexts] means every situation.
func add_widget(data: BFWidgetData, contexts: Array[StringName] = []) -> void:
	_extra_widgets.append([data, contexts])


## Widgets of modules that a layout does not have yet.
func get_extra_widgets(layout: BFHudLayout) -> Array[BFWidgetData]:
	var result: Array[BFWidgetData] = []
	for entry: Array in _extra_widgets:
		var data: BFWidgetData = entry[0]
		var contexts: Array[StringName] = entry[1]
		if (contexts.is_empty() or layout.context in contexts) and not layout.widgets.any(func(other: BFWidgetData) -> bool: return other.type == data.type):
			result.append(data)
	return result


func register_screen(id: StringName, screen: Resource) -> Error:
	return _registry.register(&"menu_screens", id, screen)


## Makes data available to bindings. [param reader] is called as reader(player_index: int) -> Variant.
func register_source(id: StringName, reader: Callable) -> void:
	_sources[id] = reader


func read_source(id: StringName, player_index: int) -> Variant:
	var reader: Callable = _sources.get(id, Callable())
	return reader.call(player_index) if reader.is_valid() else null


func get_source_ids() -> Array[StringName]:
	return _sources.keys()


func create_widget(type: StringName) -> BFWidget:
	var entry: Variant = _registry.get_entry(&"hud_widgets", type)
	if entry is PackedScene:
		return (entry as PackedScene).instantiate() as BFWidget
	if entry is GDScript:
		return (entry as GDScript).new() as BFWidget
	BFLog.error(&"hud", "Unknown widget '%s'." % type)
	return null
