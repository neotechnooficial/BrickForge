@tool
class_name BFEnemySystem
extends Node
## Keeps enemies fair and apart: only a few attack at the same time. Also makes the music more exciting.

## Enemies that may strike the same hero at once.
var attackers_per_target: int = 2

var brains: Array[BFEnemyBrain] = []

## Hero -> attacking brains.
var _turns: Dictionary[BFCharacter, Array] = {}
var _frame: int = 0


static func get_default() -> BFEnemySystem:
	return BF.service(&"enemies") as BFEnemySystem if BF.api != null else null


func add(brain: BFEnemyBrain) -> void:
	brains.append(brain)


func remove(brain: BFEnemyBrain) -> void:
	brains.erase(brain)
	end_turn(brain)


## Asks for the right to attack. Call [method end_turn] afterwards.
func take_turn(brain: BFEnemyBrain) -> bool:
	if brain.target == null:
		return false
	var list: Array = _turns.get_or_add(brain.target, [])
	if brain in list:
		return true
	if list.size() >= attackers_per_target:
		return false
	list.append(brain)
	return true


func end_turn(brain: BFEnemyBrain) -> void:
	for hero: Variant in _turns.keys():
		_turns[hero].erase(brain)
		if not is_instance_valid(hero) or _turns[hero].is_empty():
			_turns.erase(hero)


## Seconds between attacks, depending on the difficulty.
static func get_pause(seconds: float) -> float:
	return seconds * float({"easy": 1.5, "hard": 0.7}.get(BF.api.config.difficulty, 1.0))


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_frame += 1
	if _frame % 3 == 0 and brains.size() > 1:
		_keep_apart()
	if _frame % 20 == 0 and BFAudio.get_default() != null:
		var is_fighting: bool = brains.any(func(brain: BFEnemyBrain) -> bool: return brain.target != null)
		BFAudio.get_default().music.intensity = 1.0 if is_fighting else 0.0


func _keep_apart() -> void:
	for index: int in brains.size():
		var first: BFCharacter = brains[index].character
		if first.mode != BFCharacter.Mode.NORMAL:
			continue
		for other_index: int in range(index + 1, brains.size()):
			var second: BFCharacter = brains[other_index].character
			var offset: Vector3 = first.global_position - second.global_position
			var wanted: float = first.def.radius + second.def.radius + 0.15
			if absf(offset.y) > 1.5 or offset.length_squared() > wanted * wanted:
				continue
			offset.y = 0.0
			var push: Vector3 = (offset.normalized() if offset.length_squared() > 0.0001 else Vector3.RIGHT.rotated(Vector3.UP, index)) * (wanted - offset.length()) * 4.0
			first.velocity += push
			second.velocity -= push
