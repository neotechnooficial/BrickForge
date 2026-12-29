@tool
class_name BFTravel
extends RefCounted
## Fast travel, the way home after a level, and the travel menu.


static func get_flags() -> Dictionary:
	return (BF.service(&"progress") as BFProgress).data()["flags"]


static func get_point_key(world: StringName, point: StringName) -> String:
	return "travel:%s:%s" % [world, point]


static func discover(world: StringName, point: StringName) -> bool:
	if get_flags().has(get_point_key(world, point)):
		return false
	get_flags()[get_point_key(world, point)] = true
	return true


## The world players return to, or an empty name when the game has only menus.
static func get_home() -> StringName:
	var last: StringName = StringName(str(get_flags().get("world", "")))
	if BF.api.content.has_item(&"worlds", last):
		return last
	var start: StringName = BFWorldSettings.get_current().start_world
	return start if BF.api.content.has_item(&"worlds", start) else &""


static func go_home() -> bool:
	var home: StringName = get_home()
	if home.is_empty():
		return false
	var options: Dictionary = {}
	if not str(get_flags().get("door", "")).is_empty():
		options[&"door"] = get_flags()["door"]
	return BFWorld.open_world(home, options) == OK


## Found places of this world, then other worlds. "place" is the position on the map from 0 to 1.
static func list_places() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var world: BFWorld = BFLevel.current as BFWorld if BFWorld.is_in_world() else null
	if world == null:
		return result
	var points: Array[BFLevelObject] = []
	var box: Rect2 = Rect2(world.start_position.x, world.start_position.z, 0.0, 0.0)
	for object: BFLevelObject in world.get_objects().values():
		if object is BFTravelPoint:
			points.append(object)
			box = box.expand(Vector2(object.global_position.x, object.global_position.z))
	box = box.grow(5.0)
	for object: BFLevelObject in points:
		var is_found: bool = get_flags().has(get_point_key(world.def.id, object.object_name))
		var at: Vector2 = (Vector2(object.global_position.x, object.global_position.z) - box.position) / box.size
		result.append({
			"text": (object as BFTravelPoint).title if is_found else "???", "action": "travel:%s" % object.object_name, "disabled": not is_found, "place": at,
		})
	return result


static func list_worlds() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var progress: BFProgress = BF.service(&"progress")
	for id: StringName in BF.api.content.get_ids(&"worlds"):
		var def: BFWorldDef = BF.api.content.get_item(&"worlds", id) as BFWorldDef
		var is_open: bool = progress.is_unlocked(&"worlds", id)
		result.append({
			"text": def.display_name, "action": "world:%s" % id, "disabled": not is_open, "detail": "" if is_open else BFMenuActions.explain_lock(def.unlock),
			"place": def.map_position, "color": def.map_color,
		})
	return result


static func travel(point_name: String) -> void:
	BFMenus.get_default().close_all()
	if BFWorld.is_in_world():
		var world: BFWorld = BFLevel.current as BFWorld
		var point: BFLevelObject = world.find_object(StringName(point_name))
		if point != null:
			world.travel_to(point.global_transform * Vector3(0.0, 0.0, 2.6))


static func go_to_world(id: String) -> void:
	if not (BF.service(&"progress") as BFProgress).is_unlocked(&"worlds", StringName(id)):
		return
	BFMenus.get_default().close_all()
	get_flags()["world"] = id
	get_flags().erase("door")
	BFWorld.open_world(StringName(id))
