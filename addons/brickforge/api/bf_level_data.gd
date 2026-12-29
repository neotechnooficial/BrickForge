@tool
class_name BFLevelData
extends Resource
## One section of a level: everything the Level Editor places.

@export var id: StringName
@export var objects: Array[BFObjectData] = []
## Bricks built in the Level Editor. They never move.
@export var bricks: BFBrickSet = BFBrickSet.new()
@export_enum("day", "sunset", "night", "interior", "space", "sky") var environment: String = "day"
@export var fog_density: float = 0.0
## Characters below this height are defeated.
@export var kill_height: float = -12.0
@export var camera_offset: Vector3 = Vector3(0.0, 5.0, 8.0)
@export var music: StringName = &"adventure"
@export var objectives: Array[BFObjectiveData] = []
@export var logic: BFLogicGraph = BFLogicGraph.new()
## Story cast of this section. Empty uses the cast of the level.
@export var cast: Array[StringName] = []

## The section is played in this vehicle. Every player gets one.
@export var vehicle: StringName = &""
@export var can_leave_vehicle: bool = false


func find(object_name: String) -> BFObjectData:
	for object: BFObjectData in objects:
		if object.name == object_name:
			return object
	return null


## A name that is not used yet, such as "crate_3".
func make_name(base: String) -> String:
	var clean: String = base.to_snake_case().validate_node_name()
	if find(clean) == null:
		return clean
	var number: int = 2
	while find("%s_%d" % [clean, number]) != null:
		number += 1
	return "%s_%d" % [clean, number]


func add(type: StringName, object_name: String, position: Vector3, values: Dictionary = {}, yaw_degrees: float = 0.0) -> BFObjectData:
	var object: BFObjectData = BFObjectData.make(type, make_name(object_name), position, values, yaw_degrees)
	objects.append(object)
	return object
