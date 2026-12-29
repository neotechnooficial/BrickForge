@tool
class_name BFExtras
extends Node
## Switches extras on and off. Service "extras". The choice is stored in the save.

var _running: Dictionary[StringName, BFExtraEffect] = {}
var _level: BFLevel
var _level_key: int = 0


static func get_default() -> BFExtras:
	return BF.service(&"extras") as BFExtras


func _get_active() -> Array:
	return (BF.service(&"progress") as BFProgress).data()["active_extras"]


func is_active(id: StringName) -> bool:
	return String(id) in _get_active()


func set_active(id: StringName, on: bool) -> void:
	if on == is_active(id) or (on and not (BF.service(&"progress") as BFProgress).is_unlocked(&"extras", id)):
		return
	if on:
		_get_active().append(String(id))
	else:
		_get_active().erase(String(id))
	if _level != null:
		_update()
	BF.api.events.emit(&"extra_toggled", {&"id": id, &"active": on})


func toggle(id: StringName) -> void:
	set_active(id, not is_active(id))


## Starts and stops effects until they match the choice.
func _update() -> void:
	var wanted: Array[StringName] = []
	if _level != null:
		for id: String in _get_active():
			wanted.append(StringName(id))
		if (BF.service(&"progress") as BFProgress).has_map(_level.def.id):
			wanted.append(&"map")
	for id: StringName in _running.keys():
		if id not in wanted:
			_running[id].stop()
			_running.erase(id)
	for id: StringName in wanted:
		if _running.has(id):
			continue
		var extra: BFExtra = BF.api.content.get_item(&"extras", id) as BFExtra
		if id == &"map":
			extra = BFExtra.make(&"map", "Map", "", &"core.detector", 1.0, 0)
		var script: GDScript = BF.api.registry.get_entry(&"extra_effects", extra.effect) if extra != null and BF.api.registry.has_entry(&"extra_effects", extra.effect) else null
		if script == null:
			continue
		var effect: BFExtraEffect = script.new()
		effect.extra = extra
		_running[id] = effect
		effect.start()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var level: BFLevel = BFLevel.current if is_instance_valid(BFLevel.current) and BFLevel.current.session != null else null
	# A freed level equals null, so the id decides.
	var level_key: int = level.get_instance_id() if level != null else 0
	if level_key != _level_key:
		_level_key = level_key
		_level = null
		_update()
		_level = level
		_update()
	if _level == null:
		return
	for effect: BFExtraEffect in _running.values():
		effect.tick(_level, delta)
