class_name BFBot
extends RefCounted
## Plays the game through real input actions of player one.

var tree: SceneTree
var log_lines: PackedStringArray = PackedStringArray()


func _init(scene_tree: SceneTree) -> void:
	tree = scene_tree
	# Tests of editor pages leave the settings of a test run behind.
	BF.api.flow.context = {}


func character() -> BFCharacter:
	var player: BFPlayer = BF.api.players.get_player(0)
	return player.active_character as BFCharacter if player != null and is_instance_valid(player.active_character) else null


func open_level(id: StringName, free_play: bool = false, options: Dictionary = {}) -> bool:
	if BFLevel.open(id, free_play, options) != OK:
		return false
	return await wait_for(func() -> bool: return BFLevel.current != null and BFLevel.current.def != null and BFLevel.current.def.id == id and not BF.api.flow.is_loading(), 15.0)


func frames(count: int) -> void:
	for index: int in count:
		await tree.physics_frame


## Loading runs in real time while the test clock runs faster, so loading frames do not count.
func wait_for(condition: Callable, seconds: float) -> bool:
	var loading_ends: int = Time.get_ticks_msec() + 20000
	var left: int = int(seconds * 60.0)
	while left > 0:
		if condition.call():
			return true
		if BF.api.flow.is_loading() and Time.get_ticks_msec() < loading_ends:
			OS.delay_msec(1)
		else:
			left -= 1
		await tree.physics_frame
	log_lines.append("Timed out while waiting.")
	return condition.call()


func hold(action: StringName, held: bool) -> void:
	var full_name: StringName = BFInputBindings.action_name(0, action)
	if held:
		Input.action_press(full_name)
	else:
		Input.action_release(full_name)


func tap(action: StringName, frame_count: int = 4) -> void:
	hold(action, true)
	await frames(frame_count)
	hold(action, false)
	await frames(2)


func steer(direction: Vector3) -> void:
	var local: Vector3 = BF.api.camera.get_ground_basis(0).inverse() * direction
	Input.action_release(&"bf_p0_move_left")
	Input.action_release(&"bf_p0_move_right")
	Input.action_release(&"bf_p0_move_up")
	Input.action_release(&"bf_p0_move_down")
	if local.x > 0.0:
		Input.action_press(&"bf_p0_move_right", local.x)
	else:
		Input.action_press(&"bf_p0_move_left", -local.x)
	if local.z > 0.0:
		Input.action_press(&"bf_p0_move_down", local.z)
	else:
		Input.action_press(&"bf_p0_move_up", -local.z)


## Walks in a straight line and jumps when something is in the way.
func walk_to(point: Vector3, near: float = 0.5, seconds: float = 12.0) -> bool:
	var slow_frames: int = 0
	for index: int in int(seconds * 60.0):
		var who: BFCharacter = character()
		if who == null:
			return false
		var offset: Vector3 = point - who.global_position
		offset.y = 0.0
		if offset.length() <= near:
			steer(Vector3.ZERO)
			return true
		steer(offset.normalized() * clampf(offset.length(), 0.4, 1.0))
		slow_frames = slow_frames + 1 if who.get_real_velocity().length() < 0.6 else 0
		hold(&"jump", slow_frames > 8 and slow_frames % 40 < 22)
		await tree.physics_frame
	steer(Vector3.ZERO)
	log_lines.append("Did not reach %s, stopped at %s." % [point, character().global_position if character() != null else Vector3.ZERO])
	return false


func swap_to(id: StringName) -> bool:
	for index: int in 12:
		if character().def.id == id:
			return true
		await tap(&"swap")
	return character().def.id == id


func smash(object_name: StringName, seconds: float = 6.0) -> bool:
	var target: BFLevelObject = BFLevel.current.find_object(object_name)
	if target == null:
		return true
	await walk_to(target.global_position, 1.3)
	for index: int in int(seconds * 3.0):
		if BFLevel.current.find_object(object_name) == null:
			return true
		character().face_towards(BFLevel.current.find_object(object_name).global_position)
		await tap(&"attack")
		await frames(14)
	return BFLevel.current.find_object(object_name) == null


## Holds special at an object until [param done] is true.
func use(object_name: StringName, done: Callable, seconds: float = 10.0) -> bool:
	var target: BFLevelObject = BFLevel.current.find_object(object_name)
	if target == null:
		return false
	await walk_to(target.global_position, 1.2)
	hold(&"special", true)
	var result: bool = await wait_for(done, seconds)
	hold(&"special", false)
	await frames(3)
	return result


func stop() -> void:
	BF.api.time.stop_slow_motion()
	if BF.api.players.get_player(0) != null:
		for action: StringName in BFInputBindings.get_actions():
			hold(action, false)
	for player: BFPlayer in BF.api.players.get_players():
		BF.api.players.leave(player)
	BF.api.players.allow_drop_in = false
	if tree.current_scene != null:
		tree.unload_current_scene()
	await tree.process_frame
	await tree.process_frame
