class_name BFWorld
extends BFLevel
## Runs a hub or an open world. Studs and finds are saved at once, and nothing ends.

const WORLD_SCENE: String = "res://addons/brickforge/runtime/world.tscn"

var streamer: BFWorldStreamer
var day: BFDayCycle


## Options: "door" or "point", the name of the object where the party appears.
static func open_world(id: StringName, options: Dictionary = {}) -> Error:
	var context: Dictionary = {&"level": id, &"free_play": true, &"section": 0}
	if BF.api.flow.context.has(&"playtest"):
		context[&"playtest"] = BF.api.flow.context[&"playtest"]
	context.merge(options, true)
	return BF.api.flow.go_to(WORLD_SCENE, BFFlowService.State.HUB, context)


static func is_in_world() -> bool:
	return is_instance_valid(BFLevel.current) and BFLevel.current is BFWorld


func _find_def(id: StringName) -> BFLevelDef:
	return BF.api.content.get_item(&"worlds", id) as BFLevelDef


func skips_cutscenes() -> bool:
	return false


## Players come back to a world many times. The intro is shown once for each save.
func wants_intro() -> bool:
	var seen: Dictionary = BFTravel.get_flags()
	var key: String = "intro_" + String(def.id)
	if def.intro.is_empty() or seen.has(key):
		return false
	seen[key] = true
	return true


func restart() -> void:
	open_world(def.id)


func complete() -> void:
	BFLog.warn(&"world", "Worlds do not end. Use a level door to start a level.")


func get_world_def() -> BFWorldDef:
	return def as BFWorldDef


func build(level_data: BFLevelData) -> void:
	var environment: WorldEnvironment = BFLighting.make_environment(level_data.environment, level_data.fog_density)
	var sun: DirectionalLight3D = BFLighting.make_sun(level_data.environment)
	add_child(environment)
	add_child(sun)
	add_child(BFStudField.new(self))
	var objects: Array[BFObjectData] = level_data.objects
	if get_world_def().is_open_world:
		streamer = BFWorldStreamer.new(self, get_world_def().view_distance)
		var quests: Array[Resource] = []
		for id: StringName in BF.api.content.get_ids(&"quests"):
			if BFQuests.find(id).world == def.id:
				quests.append(BFQuests.find(id))
		objects = streamer.take(level_data, BFWorldStreamer.find_mentioned(level_data, quests))
	elif level_data.bricks.size() > 0:
		_build_bricks(level_data.bricks)
	for object: BFObjectData in objects:
		spawn_object(object)
	_choose_start(level_data)
	if streamer != null:
		streamer.load_around(start_position)
		add_child(streamer)
	if get_world_def().day_minutes > 0.0:
		day = BFDayCycle.new(sun, environment.environment, get_world_def().day_minutes)
		add_child(day)


## Back at the door of the last level, at a travel point, or at the start.
func _choose_start(level_data: BFLevelData) -> void:
	var context: Dictionary = BF.api.flow.context
	var wanted: String = str(context.get(&"door", context.get(&"point", "")))
	if wanted.is_empty():
		return
	var object: BFObjectData = level_data.find(wanted)
	if object != null:
		start_position = object.transform * Vector3(0.0, 0.0, 2.6)


func _physics_process(delta: float) -> void:
	super(delta)
	if session == null:
		return
	# Studs go straight into the wallet.
	if session.studs > 0:
		(BF.service(&"progress") as BFProgress).add_studs(session.studs)
		session.studs = 0


## Moves the whole party, for example to a travel point.
func travel_to(point: Vector3) -> void:
	if streamer != null:
		streamer.load_around(point)
	for index: int in party.size():
		var character: BFCharacter = party[index]
		var vehicle: BFVehicle = character.riding as BFVehicle if is_instance_valid(character.riding) else null
		if vehicle != null:
			vehicle.leave(character, true)
		character.stop_using()
		character.global_position = point + Vector3(0.9 * (index % 3) - 0.9, 0.1, 0.9 * floorf(index / 3.0))
		character.velocity = Vector3.ZERO
		character.safe_position = character.global_position
	camera.global_position = point + data.camera_offset
	BFVfx.get_default().sparkle(point + Vector3.UP, Color("8fd8ff"), 40)


func get_objective_text() -> String:
	var quests: String = BFQuests.get_default().get_text()
	return quests if not quests.is_empty() else super()


func get_map_markers() -> Array[Array]:
	var result: Array[Array] = []
	for object: BFLevelObject in get_objects().values():
		if object.has_method(&"get_map_color") and object.is_visible_in_tree():
			var color: Color = object.call(&"get_map_color")
			if color.a > 0.0:
				result.append([object.global_position, color])
	return result
