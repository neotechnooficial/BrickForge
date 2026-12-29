@tool
class_name BFInputApi
extends RefCounted
## Actions that a game or module adds to the controls, such as "hook" on the right mouse button.
## Every player gets a private copy. The options screen, the Project page and "{prompt.hook}" know them too.

class Action:
	extends RefCounted
	var id: StringName
	var display_name: String
	## Key, or a mouse button made with [method BFInputApi.mouse].
	var key: int = KEY_NONE
	## Button, [constant BFInputBindings.TRIGGER_LEFT], [constant BFInputBindings.TRIGGER_RIGHT], or -1 for none.
	var button: int = -1


var _actions: Dictionary[StringName, Action] = {}
var _players: BFPlayersService


func _init(players: BFPlayersService) -> void:
	_players = players


## Adds an action. [param key] is a key such as KEY_E, or a mouse button: api.input.mouse(MOUSE_BUTTON_RIGHT).
## [param button] is a gamepad button such as JOY_BUTTON_RIGHT_STICK, or a trigger of [BFInputBindings].
func register_action(id: StringName, key: int, button: int = -1, display_name: String = "") -> Error:
	if not BFIds.is_plain(id) and not BFIds.is_namespaced(id):
		BFLog.error(&"input", "'%s' is not a good action name. Use small letters, such as \"hook\"." % id)
		return ERR_INVALID_PARAMETER
	if BFInputBindings.KEYS.has(id) or _actions.has(id):
		BFLog.error(&"input", "The action '%s' already exists." % id)
		return ERR_ALREADY_EXISTS
	if not BFInputBindings.is_valid_key(key) or not BFInputBindings.is_valid_button(button):
		BFLog.error(&"input", "The action '%s' has an unknown key or button." % id)
		return ERR_INVALID_PARAMETER
	for other: StringName in get_all_actions():
		if (key != KEY_NONE and BFInputBindings.get_default_key(other) == key) or (button >= 0 and BFInputBindings.get_default_button(other) == button):
			BFLog.warn(&"input", "The actions '%s' and '%s' use the same key or button." % [id, other])
	var action: Action = Action.new()
	action.id = id
	action.display_name = display_name if not display_name.is_empty() else String(id).get_slice(".", String(id).count(".")).capitalize()
	action.key = key
	action.button = button
	_actions[id] = action
	BFInputBindings.refresh(_players.get_players())
	return OK


## Code of a mouse button for [method register_action].
static func mouse(button: MouseButton) -> int:
	return BFInputBindings.MOUSE + button


func get_action(id: StringName) -> Action:
	return _actions.get(id)


## Only the added actions, in the order they were registered.
func get_actions() -> Array[StringName]:
	return _actions.keys()


## The actions of BrickForge and the added ones.
func get_all_actions() -> Array[StringName]:
	var result: Array[StringName] = BFInputBindings.KEYS.keys()
	result.append_array(_actions.keys())
	return result
