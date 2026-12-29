@tool
class_name BFLevelPlacer
extends RefCounted
## Creates object data for the Level Editor.


## A prop with the gameplay settings chosen in the Prop Creator.
static func make_prop_object(prop: BFPropData, level: BFLevelData, position: Vector3, yaw_degrees: float = 0.0) -> BFObjectData:
	var values: Dictionary = prop.properties.duplicate(true)
	values[&"prop"] = prop.resource_path
	return BFObjectData.make(prop.object_type, level.make_name(String(prop.id)), position, values, yaw_degrees)


static func make_object(type: BFObjectType, level: BFLevelData, position: Vector3, yaw_degrees: float = 0.0) -> BFObjectData:
	return BFObjectData.make(type.id, level.make_name(type.display_name), position, {}, yaw_degrees)
