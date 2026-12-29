class_name BFPlayer
extends RefCounted
## One local player: a device and a party of characters.

const KEYBOARD: int = -1

var index: int
## [constant KEYBOARD] or a gamepad device id.
var device: int
var party: Array[Node] = []
var active_character: Node = null
## True while a wheel or shop takes the input of this player.
var is_in_menu: bool = false


func _init(player_index: int, input_device: int) -> void:
	index = player_index
	device = input_device


func get_move_vector() -> Vector2:
	return Input.get_vector(_action(&"move_left"), _action(&"move_right"), _action(&"move_up"), _action(&"move_down"))


func is_pressed(action: StringName) -> bool:
	return Input.is_action_pressed(_action(action))


func is_just_pressed(action: StringName) -> bool:
	return Input.is_action_just_pressed(_action(action))


func is_just_released(action: StringName) -> bool:
	return Input.is_action_just_released(_action(action))


func _action(action: StringName) -> StringName:
	return BFInputBindings.action_name(index, action)
