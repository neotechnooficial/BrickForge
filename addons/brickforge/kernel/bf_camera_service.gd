class_name BFCameraService
extends Node
## Drives the game camera with a replaceable [BFCameraMode]. Autoload: BFCamera.
## With split-screen (core.coop) players also have their own views.

var mode: BFCameraMode:
	get:
		return main.mode

## The shared picture. It keeps following all players while the screen is split.
var main: BFCameraView = BFCameraView.new()
## Player slot -> own picture, only while the screen is split.
var views: Dictionary[int, BFCameraView] = {}

var _events: BFEventBus
## Players can reduce or switch off shaking in the options.
var shake_factor: float = 1.0
var _shake: float = 0.0
var _mode_stack: Array[Array] = []
## Player slot -> [[owner, mode], ...], the last one is used.
var _player_modes: Dictionary[int, Array] = {}


func _init() -> void:
	main.mode = BFCameraFollow.new()


func setup(events: BFEventBus) -> void:
	_events = events
	events.declare(&"camera_mode_changed", {&"mode": TYPE_OBJECT})


func _process(delta: float) -> void:
	update_camera(delta)


## Scenes own their camera node and hand it to this service.
func attach(camera: Camera3D) -> void:
	main.camera = camera


func add_target(target: Node3D) -> void:
	if target not in main.targets:
		main.targets.append(target)


func remove_target(target: Node3D) -> void:
	main.targets.erase(target)


func set_targets(targets: Array[Node3D]) -> void:
	main.targets = targets


func clear_targets() -> void:
	_mode_stack.clear()
	_player_modes.clear()
	main.targets.clear()


func set_mode(new_mode: BFCameraMode) -> void:
	main.mode = new_mode
	if _events != null:
		_events.emit(&"camera_mode_changed", {&"mode": new_mode})


## Uses a mode until [method pop_mode] is called with the same owner.
## With [param player_index] only this player gets it, in an own picture.
func push_mode(mode_owner: Object, new_mode: BFCameraMode, player_index: int = -1) -> void:
	if player_index >= 0:
		var list: Array = _player_modes.get_or_add(player_index, [])
		list.append([mode_owner, new_mode])
		return
	pop_mode(mode_owner)
	_mode_stack.append([mode_owner, mode])
	set_mode(new_mode)


func pop_mode(mode_owner: Object) -> void:
	for index: int in _player_modes.keys():
		_player_modes[index] = _player_modes[index].filter(func(entry: Array) -> bool: return entry[0] != mode_owner)
		if _player_modes[index].is_empty():
			_player_modes.erase(index)
	for index: int in _mode_stack.size():
		if _mode_stack[index][0] == mode_owner:
			var previous: BFCameraMode = _mode_stack[index][1]
			_mode_stack.remove_at(index)
			if index == _mode_stack.size():
				set_mode(previous)
			else:
				_mode_stack[index][1] = previous
			return


## The mode only this player uses, or null.
func get_player_mode(player_index: int) -> BFCameraMode:
	return _player_modes[player_index][-1][1] if _player_modes.has(player_index) else null


func has_player_modes() -> bool:
	return not _player_modes.is_empty()


## True while a zone, a door reveal or a cutscene decides what everybody sees.
func has_special_mode() -> bool:
	return not _mode_stack.is_empty()


## Shakes the view for about [param strength] seconds.
func shake(strength: float) -> void:
	_shake = maxf(_shake, strength * shake_factor)


func update_camera(delta: float) -> void:
	_shake = move_toward(_shake, 0.0, delta)
	main.update(delta, _shake)
	for view: BFCameraView in views.values():
		view.update(delta, _shake)


func get_view(player_index: int) -> BFCameraView:
	return views.get(player_index, main)


## Turns stick directions into world directions for a player.
func get_ground_basis(player_index: int = 0) -> Basis:
	return get_view(player_index).get_ground_basis()


## Part of the window (0 to 1) that shows the view of a player.
func get_view_rect(player_index: int) -> Rect2:
	return get_view(player_index).rect


## Place of a world point in the window, for prompts and markers. Vector2.INF when it is behind the camera.
func project(point: Vector3, player_index: int = 0) -> Vector2:
	var view: BFCameraView = get_view(player_index)
	if not is_instance_valid(view.camera) or not view.camera.is_inside_tree() or view.camera.is_position_behind(point):
		return Vector2.INF
	var picture: Vector2 = view.camera.get_viewport().get_visible_rect().size
	return (view.camera.unproject_position(point) / picture * view.rect.size + view.rect.position) * get_viewport().get_visible_rect().size
