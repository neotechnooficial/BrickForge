@tool
class_name BFQuests
extends Node
## Keeps track of side quests. Service "quests". Saved in the progress section: quest id -> "active" or "done".

## Quest id -> tracker of a running quest.
var trackers: Dictionary[StringName, BFObjectiveTracker] = {}
## Quest id -> seconds left.
var time_left: Dictionary[StringName, float] = {}


static func get_default() -> BFQuests:
	return BF.service(&"quests") as BFQuests


static func find(id: StringName) -> BFQuest:
	return BF.api.content.get_item(&"quests", id) as BFQuest


func _get_states() -> Dictionary:
	return (BF.service(&"progress") as BFProgress).data()["quests"]


## "", "active", "ready" (back to the giver) or "done".
func get_state(id: StringName) -> String:
	var state: String = _get_states().get(String(id), "")
	return "ready" if state == "active" and is_ready(id) else state


## All tasks are done, but nobody said thanks yet.
func is_ready(id: StringName) -> bool:
	return trackers.has(id) and is_instance_valid(trackers[id]) and trackers[id].is_complete()


func is_available(id: StringName) -> bool:
	var quest: BFQuest = find(id)
	if quest == null or not get_state(id).is_empty():
		return false
	if not quest.after_quest.is_empty() and get_state(quest.after_quest) != "done":
		return false
	return quest.after_level.is_empty() or bool((BF.service(&"progress") as BFProgress).get_level(quest.after_level)["story"])


func start(id: StringName) -> bool:
	if not is_available(id):
		return false
	_get_states()[String(id)] = "active"
	BF.api.events.emit(&"quest_started", {&"id": id})
	BFHud.show_message("%s: %s" % [tr("New quest"), tr(find(id).display_name)])
	_run(id)
	return true


## Continues quests that were active when the world was closed.
func enter_level(level: BFLevel) -> void:
	trackers.clear()
	time_left.clear()
	for id: StringName in BF.api.content.get_ids(&"quests"):
		var quest: BFQuest = find(id)
		if quest.world != level.def.id:
			continue
		if get_state(id) == "active":
			_run(id)
		else:
			_show_objects(quest, false)


func _run(id: StringName) -> void:
	var level: BFLevel = BFLevel.current
	var quest: BFQuest = find(id)
	if level == null or quest.world != level.def.id:
		return
	_show_objects(quest, true)
	var tracker: BFObjectiveTracker = BFObjectiveTracker.new(level, quest.objectives)
	tracker.name = "Quest_%s" % id
	trackers[id] = tracker
	if quest.time_limit > 0.0:
		time_left[id] = quest.time_limit
	tracker.changed.connect(_on_progress.bind(id))
	level.add_child(tracker)


func _show_objects(quest: BFQuest, shown: bool) -> void:
	for object_name: StringName in quest.shows:
		var object: BFLevelObject = BFLevel.current.find_object(object_name) if BFLevel.current != null else null
		if object != null:
			object.set_present(shown)
			if shown:
				object.run_action(&"reset")


func _on_progress(id: StringName) -> void:
	if not is_ready(id):
		return
	time_left.erase(id)
	if find(id).returns_to_giver:
		BFHud.show_message(tr("Go back and tell the good news!"))
	else:
		# The tracker is still telling others about the change.
		finish.call_deferred(id)


func finish(id: StringName) -> bool:
	if not is_ready(id):
		return false
	var quest: BFQuest = find(id)
	_get_states()[String(id)] = "done"
	_close(id)
	_show_objects(quest, false)
	var progress: BFProgress = BF.service(&"progress")
	progress.add_studs(quest.studs)
	for character: StringName in quest.unlock_characters:
		progress.unlock_character(character)
	for vehicle: StringName in quest.unlock_vehicles:
		progress.unlock(&"vehicles", vehicle)
	if quest.gives_gold_brick:
		progress.add_gold_brick("quest:%s" % id)
	BFAudio.get_default().play(&"fanfare")
	BFHud.show_message("%s: %s" % [tr("Quest done"), tr(quest.display_name)])
	BF.api.events.emit(&"quest_finished", {&"id": id})
	_save()
	return true


## The quest can be started again.
func fail(id: StringName) -> void:
	if get_state(id) != "active":
		return
	_get_states().erase(String(id))
	_close(id)
	_show_objects(find(id), false)
	BFAudio.get_default().play(&"denied")
	BFHud.show_message("%s: %s" % [tr("Try again"), tr(find(id).display_name)])
	BF.api.events.emit(&"quest_failed", {&"id": id})


func _close(id: StringName) -> void:
	if is_instance_valid(trackers.get(id)):
		trackers[id].queue_free()
	trackers.erase(id)
	time_left.erase(id)


func _save() -> void:
	if BF.api.save.current_slot >= 0:
		BF.api.save.save_game()


## Lines for the HUD, one per running quest.
func get_text() -> String:
	var lines: PackedStringArray = PackedStringArray()
	for id: StringName in trackers:
		if not is_instance_valid(trackers[id]):
			continue
		var text: String = tr("Return to the quest giver") if is_ready(id) else trackers[id].get_text()
		if time_left.has(id):
			text += "  " + BFBinding.format(time_left[id], "time")
		lines.append(text)
	return "\n".join(lines)


func _physics_process(delta: float) -> void:
	if time_left.is_empty() or BF.api.time.is_paused():
		return
	for id: StringName in time_left.keys():
		time_left[id] -= delta
		if time_left[id] <= 0.0:
			fail(id)
