@tool
class_name BFObjectType
extends RefCounted
## Something that can be placed in a level. Register it with [method BFObjectsApi.register].

var id: StringName
var display_name: String
## Palette group in the Level Editor, such as "Puzzle" or "Enemies".
var group: String
var source: GDScript
## Property values that differ from the script defaults.
var defaults: Dictionary


func create() -> BFLevelObject:
	var node: BFLevelObject = source.new()
	for key: StringName in defaults:
		node.set(key, _copy(defaults[key]))
	return node


static func _copy(value: Variant) -> Variant:
	if value is Resource:
		return (value as Resource).duplicate(true)
	if value is Array:
		return (value as Array).duplicate(true)
	if value is Dictionary:
		return (value as Dictionary).duplicate(true)
	return value


## Editable properties as [method Object.get_property_list] entries.
func get_properties() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for property: Dictionary in source.get_script_property_list():
		var usage: int = property["usage"]
		var name: String = property["name"]
		if usage & PROPERTY_USAGE_EDITOR and usage & PROPERTY_USAGE_SCRIPT_VARIABLE and not name.begins_with("_"):
			result.append(property)
	return result


func get_default(property: StringName) -> Variant:
	return defaults[property] if defaults.has(property) else source.get_property_default_value(property)
