@tool
class_name BFChallenges
extends Node
## Extra tasks of a level. They run through all sections.

class Task:
	extends RefCounted
	var data: BFObjectiveData
	var rule: BFObjectiveRule
	var progress: int = 0
	var is_done: bool = false
	var was_done: bool = false


var tasks: Array[Task] = []
var _level: BFLevel


func _init(level: BFLevel) -> void:
	_level = level


func _ready() -> void:
	var before: Array = (BF.service(&"progress") as BFProgress).get_level(_level.def.id)["challenges"]
	for data: BFObjectiveData in _level.def.challenges:
		var task: Task = Task.new()
		task.data = data
		task.progress = _level.session.variables.get(_get_key(data), 0)
		task.was_done = String(data.id) in before
		task.is_done = task.progress >= data.amount
		tasks.append(task)
		if task.is_done or not BF.api.registry.has_entry(&"objectives", data.kind):
			continue
		var script: GDScript = BF.api.registry.get_entry(&"objectives", data.kind)
		task.rule = script.new()
		task.rule.setup(_level, data)
		task.rule.report = _advance.bind(task)
		task.rule.start()


static func _get_key(data: BFObjectiveData) -> StringName:
	return StringName("challenge_" + String(data.id))


func _advance(amount: int, task: Task) -> void:
	if task.is_done:
		return
	task.progress = mini(task.progress + amount, task.data.amount)
	_level.session.variables[_get_key(task.data)] = task.progress
	if task.progress >= task.data.amount:
		_finish(task)


func _finish(task: Task) -> void:
	task.is_done = true
	if task.rule != null:
		task.rule.stop()
	if String(task.data.id) not in _level.session.challenges:
		_level.session.challenges.append(String(task.data.id))
	if not task.was_done:
		BFHud.show_message("%s %s" % [tr("Challenge done:"), tr(task.data.text)], 3.0)
		BFAudio.get_default().play(&"collect")


## Tasks such as "without a defeat" are decided at the end of the level.
func finish_level() -> void:
	for task: Task in tasks:
		if not task.is_done and task.rule != null and task.rule.is_met_at_end():
			_finish(task)


func _physics_process(delta: float) -> void:
	for task: Task in tasks:
		if task.rule != null and not task.is_done:
			task.rule.tick(delta)


func _exit_tree() -> void:
	for task: Task in tasks:
		if task.rule != null and not task.is_done:
			task.rule.stop()
