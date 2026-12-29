@tool
class_name BFSuperStory
extends Node
## Plays all story levels one after the other and counts studs and time. Service "super_story".

var is_running: bool = false
var studs: int = 0
var seconds: float = 0.0

var _levels: Array[StringName] = []


static func get_default() -> BFSuperStory:
	return BF.service(&"super_story") as BFSuperStory


## Available after the story of every level was finished once.
static func is_available() -> bool:
	var progress: BFProgress = BF.service(&"progress")
	var ids: Array[StringName] = BFProgress.get_story_levels()
	return ids.size() > 1 and ids.all(func(id: StringName) -> bool: return bool(progress.get_level(id)["story"]))


func start() -> void:
	is_running = true
	studs = 0
	seconds = 0.0
	_levels = BFProgress.get_story_levels()
	_open_next()


func cancel() -> void:
	is_running = false


## Returns true when another level begins.
func on_level_completed(session: BFSession) -> bool:
	if not is_running:
		return false
	studs += session.studs
	seconds += session.seconds
	if not _levels.is_empty():
		_open_next()
		return true
	is_running = false
	var progress: BFProgress = BF.service(&"progress")
	var best: Dictionary = progress.data()["super_story"]
	if best.is_empty():
		for index: int in BFEconomySettings.get_current().gold_for_super_story:
			progress.add_gold_brick("super_story_%d" % index)
	best["studs"] = maxi(int(best.get("studs", 0)), studs)
	best["seconds"] = minf(float(best.get("seconds", INF)), seconds)
	return false


func _open_next() -> void:
	BFLevel.open(_levels.pop_front() as StringName)
