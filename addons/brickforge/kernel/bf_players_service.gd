class_name BFPlayersService
extends Node
## Local players: joining, leaving, devices, parties and character swapping. Autoload: BFPlayers.

const NO_DEVICE: int = -2

var max_players: int = 2
## When true, pressing start on a free device joins the game.
var allow_drop_in: bool = false

var _events: BFEventBus
## Slot index -> player. A slot keeps its index when another player leaves.
var _players: Dictionary[int, BFPlayer] = {}


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func setup(events: BFEventBus) -> void:
	_events = events
	events.declare(&"player_join_requested", {&"device": TYPE_INT}, true)
	events.declare(&"player_joined", {&"player": TYPE_OBJECT})
	events.declare(&"player_left", {&"player": TYPE_OBJECT})
	events.declare(&"player_device_changed", {&"player": TYPE_OBJECT})
	events.declare(&"player_device_lost", {&"player": TYPE_OBJECT})
	events.declare(&"character_swapped", {&"player": TYPE_OBJECT, &"from": TYPE_OBJECT, &"to": TYPE_OBJECT})


func _ready() -> void:
	Input.joy_connection_changed.connect(_on_joy_connection_changed)


func _input(event: InputEvent) -> void:
	if not allow_drop_in or not event.is_pressed() or event.is_echo():
		return
	var device: int = _device_of(event)
	if device == NO_DEVICE or get_player_by_device(device) != null:
		return
	if _is_start(event) and _players.size() < max_players:
		if join(device) != null:
			get_viewport().set_input_as_handled()
	elif _players.size() == 1:
		# A single player may pick up another device at any time.
		var only: BFPlayer = _players.values()[0]
		set_device(only, device)


func join(device: int) -> BFPlayer:
	if _players.size() >= max_players or get_player_by_device(device) != null:
		return null
	if _events != null and _events.emit(&"player_join_requested", {&"device": device}).is_cancelled():
		return null
	var index: int = 0
	while _players.has(index):
		index += 1
	var player: BFPlayer = BFPlayer.new(index, device)
	_players[index] = player
	BFInputBindings.apply(index, device)
	_emit(&"player_joined", {&"player": player})
	return player


func leave(player: BFPlayer) -> void:
	if _players.get(player.index) != player:
		return
	_players.erase(player.index)
	BFInputBindings.remove(player.index)
	_emit(&"player_left", {&"player": player})


func set_device(player: BFPlayer, device: int) -> Error:
	var owner_of_device: BFPlayer = get_player_by_device(device)
	if owner_of_device != null and owner_of_device != player:
		return ERR_ALREADY_IN_USE
	player.device = device
	BFInputBindings.apply(player.index, device)
	_emit(&"player_device_changed", {&"player": player})
	return OK


func get_player(index: int) -> BFPlayer:
	return _players.get(index)


func get_player_by_device(device: int) -> BFPlayer:
	for player: BFPlayer in _players.values():
		if player.device == device:
			return player
	return null


## Players sorted by slot.
func get_players() -> Array[BFPlayer]:
	var result: Array[BFPlayer] = []
	var indices: Array[int] = _players.keys()
	indices.sort()
	for index: int in indices:
		result.append(_players[index])
	return result


## The player who controls [param character], or null for AI characters.
func get_controller_of(character: Node) -> BFPlayer:
	for player: BFPlayer in _players.values():
		if player.active_character == character:
			return player
	return null


## Sets the party and takes control of the first character nobody else controls.
func set_party(player: BFPlayer, characters: Array[Node]) -> void:
	player.party = characters.duplicate()
	player.active_character = null
	cycle_character(player)


func swap_to(player: BFPlayer, character: Node) -> Error:
	if character not in player.party:
		return ERR_DOES_NOT_EXIST
	if character == player.active_character:
		return OK
	if get_controller_of(character) != null:
		return ERR_ALREADY_IN_USE
	var previous: Node = player.active_character if is_instance_valid(player.active_character) else null
	player.active_character = character
	_emit(&"character_swapped", {&"player": player, &"from": previous, &"to": character})
	return OK


## Takes the next free character. Players can share a party: taken characters are skipped.
func cycle_character(player: BFPlayer, direction: int = 1) -> Error:
	var count: int = player.party.size()
	var start: int = player.party.find(player.active_character) if player.active_character != null else -1
	if start == -1 and direction < 0:
		start = 0
	for step: int in range(1, count + 1):
		var candidate: Node = player.party[posmod(start + step * direction, count)]
		if candidate != player.active_character and get_controller_of(candidate) == null:
			return swap_to(player, candidate)
	return ERR_UNAVAILABLE


func _device_of(event: InputEvent) -> int:
	if event is InputEventKey:
		return BFPlayer.KEYBOARD
	if event is InputEventJoypadButton:
		return event.device
	return NO_DEVICE


func _is_start(event: InputEvent) -> bool:
	if event is InputEventKey:
		var key: InputEventKey = event
		return key.physical_keycode in [KEY_ENTER, BFInputBindings.get_key(&"start")]
	var button: InputEventJoypadButton = event as InputEventJoypadButton
	return button != null and button.button_index == BFInputBindings.get_button(&"start")


func _on_joy_connection_changed(device: int, connected: bool) -> void:
	var player: BFPlayer = get_player_by_device(device)
	if player != null and not connected:
		_emit(&"player_device_lost", {&"player": player})


func _emit(id: StringName, data: Dictionary) -> void:
	if _events != null:
		_events.emit(id, data)
