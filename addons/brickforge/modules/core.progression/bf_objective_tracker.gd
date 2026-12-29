@tool
class_name BFObjectiveTracker
extends Node
## Follows the objectives of a section step by step. Without objectives only the level end counts.

signal changed

class Entry:
	extends RefCounted
	var data: BFObjectiveData
	var progress: int = 0
	var is_done: bool = false


var entries: Array[Entry] = []

var _level: BFLevel
var _rules: Dictionary[Entry, BFObjectiveRule] = {}


## Without a list the objectives of the section are used.
func _init(level: BFLevel, list: Variant = null) -> void:
	_level = level
	for data: BFObjectiveData in (list as Array if list is Array else level.data.objectives):
		var entry: Entry = Entry.new()
		entry.data = data
		entries.append(entry)


func _ready() -> void:
	_activate_step()


func get_active() -> Array[Entry]:
	var step: int = _current_step()
	return entries.filter(func(entry: Entry) -> bool: return not entry.is_done and entry.data.step == step)


## Text for the HUD.
func get_text() -> String:
	var lines: PackedStringArray = PackedStringArray()
	for entry: Entry in get_active():
		var counter: String = " (%d/%d)" % [entry.progress, entry.data.amount] if entry.data.amount > 1 else ""
		lines.append(tr(entry.data.text) + counter)
	return "\n".join(lines)


func _exit_tree() -> void:
	for rule: BFObjectiveRule in _rules.values():
		rule.stop()
	_rules.clear()


func advance(entry: Entry, amount: int = 1) -> void:
	if entry.is_done:
		return
	entry.progress = mini(entry.progress + amount, entry.data.amount)
	if entry.progress >= entry.data.amount:
		entry.is_done = true
		var rule: BFObjectiveRule = _rules.get(entry)
		if rule != null:
			rule.stop()
			_rules.erase(entry)
		BF.api.events.emit(&"objective_completed", {&"id": entry.data.id, &"data": entry.data})
		_activate_step()
	changed.emit()


func complete(id: StringName) -> void:
	for entry: Entry in entries:
		if entry.data.id == id:
			advance(entry, entry.data.amount)


func is_complete() -> bool:
	return entries.all(func(entry: Entry) -> bool: return entry.is_done or entry.data.is_optional)


func _current_step() -> int:
	var step: int = 1 << 30
	for entry: Entry in entries:
		if not entry.is_done and not entry.data.is_optional:
			step = mini(step, entry.data.step)
	return step


func _activate_step() -> void:
	for entry: Entry in get_active():
		if _rules.has(entry):
			continue
		var script: GDScript = BF.api.registry.get_entry(&"objectives", entry.data.kind)
		if script == null:
			BFLog.error(&"level", "Unknown objective kind '%s'." % entry.data.kind)
			continue
		var rule: BFObjectiveRule = script.new()
		rule.setup(_level, entry.data)
		rule.report = func(amount: int) -> void: advance(entry, amount)
		_rules[entry] = rule
		rule.start()


func _physics_process(delta: float) -> void:
	for entry: Entry in _rules.keys():
		_rules[entry].tick(delta)
