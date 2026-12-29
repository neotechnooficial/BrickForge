@tool
class_name BFIntent
extends RefCounted
## What a character wants to do this frame. Written by players, partner AI, enemies and tests.

## Direction on the ground, length 0 to 1.
var move: Vector3 = Vector3.ZERO
## Raw stick for climbing and menus: x right, y up.
var stick: Vector2 = Vector2.ZERO
## Up (1) or down (-1) while flying. Players use buttons instead.
var climb: float = 0.0

var _held: Dictionary[StringName, bool] = {}
var _previous: Dictionary[StringName, bool] = {}


func set_held(action: StringName, held: bool) -> void:
	_held[action] = held


func is_held(action: StringName) -> bool:
	return _held.get(action, false)


func is_pressed(action: StringName) -> bool:
	return _held.get(action, false) and not _previous.get(action, false)


func is_released(action: StringName) -> bool:
	return not _held.get(action, false) and _previous.get(action, false)


## Call after the character has used the intent.
func finish_frame() -> void:
	_previous = _held.duplicate()


func clear() -> void:
	move = Vector3.ZERO
	stick = Vector2.ZERO
	climb = 0.0
	_held.clear()
