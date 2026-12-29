@tool
class_name BFPlaytest
extends Node
## Starts one level section with the options chosen in the Level Editor.
## Saves go to their own folder, so a test never changes a real game.

const OPTIONS: String = "user://brickforge_playtest.json"
const SECTION: String = "user://brickforge_playtest.tres"
const SCENE: String = "res://addons/brickforge/runtime/playtest.tscn"
## Character, vehicle, enemy or boss that is tried out on the test course.
const ITEM: String = "user://brickforge_playtest_item.tres"
const COURSE: String = "res://addons/brickforge/runtime/test_course/course.tres"
const SAVES: String = "user://playtest_saves"


## Stores the section as it is right now, saved or not.
static func prepare(data: BFLevelData, options: Dictionary) -> Error:
	var result: Error = _store_options(options)
	return result if result != OK else ResourceSaver.save(data.duplicate(true), SECTION)


## Prepares the test course for one thing. [param options] needs "kind": "character", "vehicle", "enemy" or "boss".
static func prepare_course(item: Resource, options: Dictionary) -> Error:
	var result: Error = _store_options(options)
	return result if result != OK else ResourceSaver.save(item.duplicate(true), ITEM)


static func _store_options(options: Dictionary) -> Error:
	var file: FileAccess = FileAccess.open(OPTIONS, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(options))
	file.close()
	return OK


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	if not OS.has_feature("editor"):
		BFLog.error(&"playtest", "Play-tests only run from the editor.")
		return
	var file: FileAccess = FileAccess.open(OPTIONS, FileAccess.READ)
	var options: Dictionary = BFSafeData.parse_json(file.get_as_text()) if file != null else {}
	if options.has("kind") and ResourceLoader.exists(ITEM):
		run_course(load(ITEM), str(options["kind"]))
		return
	if options.is_empty() or not ResourceLoader.exists(SECTION):
		BFLog.error(&"playtest", "Start a play-test from the Level Editor.")
		return
	run(options, load(SECTION) as BFLevelData)


static func run(options: Dictionary, data: BFLevelData) -> Error:
	BF.api.save.directory = SAVES
	BF.api.save.new_game(0)
	var progress: BFProgress = BF.service(&"progress")
	var free_play: bool = options.get("free_play", false)
	if free_play:
		for id: StringName in BFProgress.list_ids(&"characters"):
			progress.unlock_character(id)
	var cast: Array[StringName] = []
	for id: Variant in options.get("cast", []) as Array:
		cast.append(StringName(str(id)))
	var test: Dictionary = {&"data": data, &"section": int(options.get("section", 0)), &"god": options.get("god", false), &"overlay": options.get("overlay", false)}
	var start: Array = options.get("start", [])
	if start.size() == 3:
		test[&"start"] = Vector3(float(start[0]), float(start[1]), float(start[2]))
	if options.get("category", "") == "worlds":
		return BFWorld.open_world(StringName(str(options["level"])), {&"cast": cast, &"playtest": test})
	return BFLevel.open(StringName(str(options.get("level", ""))), free_play, {&"section": test[&"section"], &"cast": cast, &"playtest": test})


## Starts the test course with one character, vehicle, enemy or boss.
static func run_course(item: Resource, kind: String) -> Error:
	BF.api.save.directory = SAVES
	BF.api.save.new_game(0)
	var level: BFLevelDef = (load(COURSE) as BFLevelDef).duplicate() as BFLevelDef
	var data: BFLevelData = level.load_section(0).duplicate() as BFLevelData
	var cast: Array[StringName] = []
	if kind == "vehicle":
		BF.api.content.add(&"vehicles", item)
		data.vehicle = item.get(&"id")
		data.can_leave_vehicle = true
		if (item as BFVehicleDef).type == &"core.water":
			data.find("start").transform.origin = data.find("boat_start").transform.origin
	elif kind in ["enemy", "boss"]:
		BF.api.content.add(&"enemies" if kind == "enemy" else &"bosses", item)
		data.objects.assign(data.objects.filter(func(object: BFObjectData) -> bool: return absf(object.transform.origin.z) > 3.0 or absf(object.transform.origin.x) > 14.0 or object.name.begins_with("ground")))
		if kind == "enemy":
			data.add(&"core.enemy", "enemies", Vector3(0, 0, -4), {&"enemy": item.get(&"id"), &"count": 2, &"respawn_seconds": 3.0})
		else:
			data.add(&"core.boss", "boss", Vector3(0, 0, -6), {&"boss": item.get(&"id"), &"appears": "start"})
			data.add(&"core.cannon", "cannon", Vector3(8, 0, 6))
	else:
		BF.api.content.add(&"characters", item)
		cast.append(StringName(str(item.get(&"id"))))
	for id: StringName in BFProgress.list_ids(&"characters"):
		if cast.size() < 2 and id not in cast:
			cast.append(id)
	BF.api.content.add(&"levels", level)
	return BFLevel.open(level.id, false, {&"cast": cast, &"playtest": {&"data": data, &"section": 0}})
