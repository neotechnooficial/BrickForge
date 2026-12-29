@tool
class_name BFObjectsApi
extends RefCounted
## Registration of level objects. They appear in the Level Editor palette.

var _registry: BFRegistryService
## Extra properties added by modules: script class name -> Array of [name, default].
var extra_properties: Dictionary[StringName, Array] = {}


func _init(registry: BFRegistryService) -> void:
	_registry = registry


func register(id: StringName, display_name: String, group: String, script: GDScript, defaults: Dictionary = {}) -> Error:
	var type: BFObjectType = BFObjectType.new()
	type.id = id
	type.display_name = display_name
	type.group = group
	type.source = script
	type.defaults = defaults
	return _registry.register(&"object_types", id, type)


## Adds a property to all objects of a class, for example "xp_reward" on "BFEnemySpawn".
## Read it at runtime with get_meta(). Call this in module.gd, so the default value exists in the game too.
func add_property(object_class: StringName, name: StringName, default_value: Variant) -> void:
	if not extra_properties.has(object_class):
		extra_properties[object_class] = []
	extra_properties[object_class].append([name, default_value])


func get_type(id: StringName) -> BFObjectType:
	return _registry.get_entry(&"object_types", id)


func get_extra_properties(script: Script) -> Array[Array]:
	var result: Array[Array] = []
	var current: Script = script
	while current != null:
		for entry: Array in extra_properties.get(current.get_global_name(), []):
			result.append(entry)
		current = current.get_base_script()
	return result


## Creates a node for placed data. Returns null when the type is unknown.
func instantiate(data: BFObjectData) -> BFLevelObject:
	var type: BFObjectType = get_type(data.type)
	if type == null:
		BFLog.error(&"objects", "Unknown object type '%s'. Is its module enabled?" % data.type)
		return null
	var node: BFLevelObject = type.create()
	node.name = data.name if not data.name.is_empty() else String(data.type).get_extension()
	node.object_name = StringName(data.name)
	node.transform = data.transform
	for entry: Array in get_extra_properties(type.source):
		node.set_meta(entry[0], entry[1])
	for key: StringName in data.properties:
		if node.has_meta(key) or key not in node:
			node.set_meta(key, data.properties[key])
		else:
			node.set(key, BFObjectType._copy(data.properties[key]))
	return node
