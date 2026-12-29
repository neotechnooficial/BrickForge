@tool
class_name BFLogicApi
extends RefCounted
## Registration of Logic Graph nodes, and the variables they share.

class NodeType:
	extends RefCounted
	var id: StringName
	var display_name: String
	## "Events", "Conditions", "Actions", "Flow" or your own.
	var category: String
	var source: GDScript


## Variables that last until the game is closed.
var globals: Dictionary[StringName, Variant] = {}

var _registry: BFRegistryService


func _init(registry: BFRegistryService) -> void:
	_registry = registry


## [param script] extends [BFLogicNode]. Its exported properties can be edited in the Logic page.
func register_node(id: StringName, display_name: String, category: String, script: GDScript) -> Error:
	var type: NodeType = NodeType.new()
	type.id = id
	type.display_name = display_name
	type.category = category
	type.source = script
	return _registry.register(&"logic_nodes", id, type)


func get_type(id: StringName) -> NodeType:
	return _registry.get_entry(&"logic_nodes", id) as NodeType


## Creates a node from its data, or null when the type is unknown.
func create(data: BFLogicNodeData) -> BFLogicNode:
	var type: NodeType = get_type(data.type)
	if type == null:
		return null
	var node: BFLogicNode = type.source.new()
	for key: StringName in data.properties:
		node.set(key, data.properties[key])
	return node


## Scopes: "level", "save" and "global".
func get_variable(scope: String, name: StringName) -> Variant:
	return _get_store(scope).get(_key(scope, name), 0)


func set_variable(scope: String, name: StringName, value: Variant) -> void:
	_get_store(scope)[_key(scope, name)] = value
	BF.api.events.emit(&"variable_changed", {&"scope": scope, &"name": name, &"value": value})


## Saves are JSON and use normal text as keys.
static func _key(scope: String, name: StringName) -> Variant:
	return String(name) if scope == "save" else name


func _get_store(scope: String) -> Dictionary:
	match scope:
		"save":
			return (BF.service(&"progress") as BFProgress).data()["variables"]
		"level":
			return BFSession.current.variables if BFSession.current != null else {}
	return globals
