@tool
class_name BFNpcObjective
extends BFObjectiveRule
## Talk: speak with the target. Escort: bring the target to the object named in "event".

const NEAR: float = 4.5

var _is_escort: bool = false


func start() -> void:
	_is_escort = data.kind == &"core.escort"
	var npc: BFNpc = level.find_object(data.target) as BFNpc
	if npc == null:
		BFLog.warn(&"world", "The objective '%s' needs a person named '%s'." % [data.text, data.target])
	elif _is_escort:
		npc.run_action(&"follow")
	else:
		npc.triggered.connect(_on_triggered)


func _on_triggered(event: StringName, _data: Dictionary) -> void:
	if event == &"talked":
		report.call(1)


func tick(_delta: float) -> void:
	if not _is_escort:
		return
	var npc: BFNpc = level.find_object(data.target) as BFNpc
	var goal: BFLevelObject = level.find_object(data.event)
	if npc != null and goal != null and is_instance_valid(npc.actor) and npc.actor.global_position.distance_to(goal.global_position) <= NEAR:
		npc.run_action(&"stay")
		npc.send(&"arrived")
		report.call(data.amount)


func stop() -> void:
	var npc: BFNpc = level.find_object(data.target) as BFNpc if is_instance_valid(level) else null
	if npc != null and npc.triggered.is_connected(_on_triggered):
		npc.triggered.disconnect(_on_triggered)
