@tool
class_name BFObjectData
extends Resource
## One placed object of a level.

## Unique in the level. The Logic Graph uses this name.
@export var name: String = ""
@export var type: StringName
@export var transform: Transform3D = Transform3D.IDENTITY
## Only values that differ from the defaults.
@export var properties: Dictionary[StringName, Variant] = {}


static func make(object_type: StringName, object_name: String, position: Vector3, values: Dictionary = {}, yaw_degrees: float = 0.0) -> BFObjectData:
	var data: BFObjectData = BFObjectData.new()
	data.type = object_type
	data.name = object_name
	data.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(yaw_degrees)), position)
	data.properties.assign(values)
	return data
