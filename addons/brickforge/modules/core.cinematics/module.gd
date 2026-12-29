@tool
extends BFModule


func _register(api: BFApi) -> void:
	api.events.declare(&"cutscene_started", {&"id": TYPE_STRING_NAME})
	api.events.declare(&"cutscene_finished", {&"id": TYPE_STRING_NAME, &"skipped": TYPE_BOOL})
	api.events.declare(&"cutscene_event", {&"id": TYPE_STRING_NAME, &"name": TYPE_STRING_NAME})
	var player: BFCutscenePlayer = BFCutscenePlayer.new()
	player.name = "Cutscenes"
	api.host.add_child(player)
	api.services.provide(&"cutscenes", player, BFCutscenePlayer)
	var talk: BFDialoguePlayer = BFDialoguePlayer.new()
	talk.name = "Dialogue"
	api.host.add_child(talk)
	api.services.provide(&"dialogue", talk, BFDialoguePlayer)
	api.logic.register_node(&"core.play_cutscene", "Play Cutscene", "Actions", preload("nodes/bf_logic_cutscene.gd"))
	api.logic.register_node(&"core.say", "Say Something", "Actions", preload("nodes/bf_logic_say.gd"))
	api.logic.register_node(&"core.camera_path", "Move the Camera", "Actions", preload("nodes/bf_logic_camera_path.gd"))
	api.events.subscribe(&"level_started", _play_intro)
	api.events.subscribe(&"level_ending", _play_outro)


func _play_intro(event: BFEvent) -> void:
	var level: BFLevel = event.data[&"level"]
	# Tests of one section start at once.
	if level.section == 0 and level.wants_intro() and not BF.api.flow.context.has(&"playtest"):
		BFCutscenePlayer.get_default().play(level.def.intro, level)


## The level waits with its results until the cutscene is over.
func _play_outro(event: BFEvent) -> void:
	var level: BFLevel = event.data[&"level"]
	var player: BFCutscenePlayer = BFCutscenePlayer.get_default()
	if player.play(level.def.outro, level):
		event.cancel()
		player.finished.connect(level.finish, CONNECT_ONE_SHOT)
