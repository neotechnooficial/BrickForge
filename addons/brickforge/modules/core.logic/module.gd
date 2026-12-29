@tool
extends BFModule

const NODES: Array[Array] = [
	["core.object_event", "When an Object …", "Events", preload("nodes/bf_logic_object_event.gd")],
	["core.level_start", "When the Level Starts", "Events", preload("nodes/bf_logic_level_start.gd")],
	["core.timer", "Timer", "Events", preload("nodes/bf_logic_timer.gd")],
	["core.game_event", "When the Game Reports …", "Events", preload("nodes/bf_logic_game_event.gd")],
	["core.objective_done", "When an Objective is Done", "Events", preload("nodes/bf_logic_objective_done.gd")],
	["core.has_tag", "Has Ability?", "Conditions", preload("nodes/bf_logic_has_tag.gd")],
	["core.count", "Is There Enough?", "Conditions", preload("nodes/bf_logic_count.gd")],
	["core.compare", "Compare Variable", "Conditions", preload("nodes/bf_logic_compare.gd")],
	["core.is_free_play", "Free Play?", "Conditions", preload("nodes/bf_logic_is_free_play.gd")],
	["core.object_action", "Tell an Object to …", "Actions", preload("nodes/bf_logic_object_action.gd")],
	["core.move_object", "Move an Object", "Actions", preload("nodes/bf_logic_move_object.gd")],
	["core.set_variable", "Change Variable", "Actions", preload("nodes/bf_logic_set_variable.gd")],
	["core.message", "Show Message", "Actions", preload("nodes/bf_logic_message.gd")],
	["core.reward", "Give Reward", "Actions", preload("nodes/bf_logic_reward.gd")],
	["core.show_place", "Look at an Object", "Actions", preload("nodes/bf_logic_show_place.gd")],
	["core.teleport", "Teleport the Party", "Actions", preload("nodes/bf_logic_teleport.gd")],
	["core.start_minigame", "Start Mini-Game", "Actions", preload("nodes/bf_logic_minigame.gd")],
	["core.play_sound", "Play Sound or Music", "Actions", preload("nodes/bf_logic_sound.gd")],
	["core.advance_objective", "Advance Objective", "Actions", preload("nodes/bf_logic_objective.gd")],
	["core.complete_level", "Complete the Level", "Actions", preload("nodes/bf_logic_complete_level.gd")],
	["core.send_event", "Send Signal", "Actions", preload("nodes/bf_logic_send_event.gd")],
	["core.shake", "Shake the Camera", "Actions", preload("nodes/bf_logic_shake.gd")],
	["core.wait", "Wait", "Flow", preload("nodes/bf_logic_wait.gd")],
	["core.sequence", "Sequence", "Flow", preload("nodes/bf_logic_sequence.gd")],
	["core.all", "All Together", "Flow", preload("nodes/bf_logic_all.gd")],
	["core.random", "Random", "Flow", preload("nodes/bf_logic_random.gd")],
	["core.once", "Only Once", "Flow", preload("nodes/bf_logic_once.gd")],
	["core.loop", "Repeat", "Flow", preload("nodes/bf_logic_loop.gd")],
]


func _register(api: BFApi) -> void:
	api.events.declare(&"logic_signal", {&"name": TYPE_STRING, &"character": TYPE_OBJECT})
	api.events.declare(&"variable_changed", {&"scope": TYPE_STRING, &"name": TYPE_STRING_NAME, &"value": TYPE_NIL})
	for entry: Array in NODES:
		api.logic.register_node(StringName(str(entry[0])), str(entry[1]), str(entry[2]), entry[3] as GDScript)


func _start(_api: BFApi) -> void:
	if EngineDebugger.is_active() and not EngineDebugger.has_capture("brickforge"):
		EngineDebugger.register_message_capture("brickforge", BFLogicRunner.on_debugger_message)
		EngineDebugger.send_message("brickforge:ready", [])
