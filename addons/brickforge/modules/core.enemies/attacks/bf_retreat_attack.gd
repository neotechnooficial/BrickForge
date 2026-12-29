@tool
class_name BFRetreatAttack
extends BFEnemyAttack
## Leaves to a place that heroes cannot reach, stays and returns.

## Object of the level to stand on. Empty floats above the arena.
@export var place: StringName = &""
@export_range(0.5, 60.0, 0.5) var stay_seconds: float = 5.0
@export_range(1.0, 40.0, 0.5) var speed: float = 12.0
## Attack from up there.
@export var attack: BFEnemyAttack

var _goal: Vector3
var _back: Vector3
var _running: BFEnemyAttack
var _was_there: bool = false
var _left_at: float = 0.0


func get_title() -> String:
	return "Retreat"


func _begin(brain: BFEnemyBrain) -> void:
	_back = brain.character.global_position
	var object: BFLevelObject = brain.level.find_object(place)
	_goal = object.global_position if object != null else brain.home + Vector3.UP * 5.0
	brain.character.mode = BFCharacter.Mode.LOCKED
	if attack != null:
		_running = attack.duplicate() as BFEnemyAttack


func _tick(brain: BFEnemyBrain, delta: float) -> bool:
	var who: BFCharacter = brain.character
	who.velocity = Vector3.ZERO
	if _left_at > 0.0:
		who.global_position = who.global_position.move_toward(_back, speed * delta)
		return who.global_position.distance_to(_back) < 0.05
	who.global_position = who.global_position.move_toward(_goal, speed * delta)
	if not _was_there:
		if who.global_position.distance_to(_goal) < 0.05:
			_was_there = true
			time = 0.0
			if _running != null:
				_running.start(brain)
		return false
	if _running != null and _running.update(brain, delta):
		_running = attack.duplicate() as BFEnemyAttack
		_running.start(brain)
	if time > stay_seconds:
		_left_at = time
		if _running != null:
			_running.stop(brain)
			_running = null
	return false


func _end(brain: BFEnemyBrain) -> void:
	if _running != null:
		_running.stop(brain)
		_running = null
	if brain.character.mode == BFCharacter.Mode.LOCKED:
		brain.character.mode = BFCharacter.Mode.NORMAL
