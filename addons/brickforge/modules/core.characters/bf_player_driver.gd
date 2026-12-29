@tool
class_name BFPlayerDriver
extends Node
## Turns the input of all players into character intents. Movement is relative to the camera.

const ACTIONS: Array[StringName] = [&"jump", &"attack", &"special", &"special_alt", &"guard", &"leave_vehicle"]


func _init() -> void:
	# Before the characters, so input is used in the same frame.
	process_physics_priority = -100


func _physics_process(_delta: float) -> void:
	for player: BFPlayer in BF.api.players.get_players():
		if not is_instance_valid(player.active_character):
			continue
		var character: BFCharacter = player.active_character as BFCharacter
		if player.is_in_menu:
			character.intent.clear()
			continue
		var stick: Vector2 = player.get_move_vector()
		character.intent.stick = Vector2(stick.x, -stick.y)
		character.intent.move = BF.api.camera.get_ground_basis(player.index) * Vector3(stick.x, 0.0, stick.y)
		for action: StringName in ACTIONS + BF.api.input.get_actions():
			character.intent.set_held(action, player.is_pressed(action))
		if player.is_just_pressed(&"swap") and character.mode != BFCharacter.Mode.LOCKED:
			if character.riding != null:
				character.riding.call(&"on_swap", character)
			elif not _swap_for_obstacle(player, character):
				swap(player)


static func swap(player: BFPlayer) -> void:
	var previous: BFCharacter = player.active_character as BFCharacter
	if previous != null and previous.busy_with != null:
		previous.stop_using()
	var changed: bool = BF.api.players.cycle_character(player) == OK
	# Friends who are down are skipped. Without a time limit somebody must be able to give up for them.
	for step: int in player.party.size():
		var next: BFCharacter = player.active_character as BFCharacter
		if changed and next.is_down() and next.has_downed_limit():
			BF.api.players.cycle_character(player)
	if changed and player.active_character != previous:
		BFAudio.get_default().play(&"swap")
		if previous != null:
			previous.intent.clear()
		var current: BFCharacter = player.active_character as BFCharacter
		BFVfx.get_default().ring(current.global_position, Color.WHITE, 0.9)


## Free Play: right after an obstacle was refused, swap brings the best character for it.
static func _swap_for_obstacle(player: BFPlayer, character: BFCharacter) -> bool:
	var level: BFLevel = BFLevel.current
	if level == null or not level.is_free_play or not BFInteractable.was_refused(character):
		return false
	return level.swap_to_matching(player, BFInteractable.last_refused[character].required)
