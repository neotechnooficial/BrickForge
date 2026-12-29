class_name BFSelfCheck
extends Node
## Checks a finished game: Game.exe --headless -- --bf-check
## Starts the first world or level, waits a moment, prints the result and quits. Nothing is saved.

const ARGUMENT: String = "--bf-check"
const FRAMES: int = 180

var _problems: PackedStringArray = PackedStringArray()
var _frames: int = 0
var _is_ending: bool = false


static func is_wanted() -> bool:
	return ARGUMENT in OS.get_cmdline_user_args()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


func _run() -> void:
	var kernel: BFKernelService = get_parent() as BFKernelService
	for id: StringName in kernel.module_errors:
		_problems.append("module %s: %s" % [id, ", ".join(kernel.module_errors[id])])
	BF.api.save.directory = "user://brickforge_check"
	BF.api.save.new_game(0)
	BF.api.save.current_slot = -1
	await get_tree().process_frame
	var result: Error = ERR_DOES_NOT_EXIST
	if BFTravel.go_home():
		result = OK
	elif not BFProgress.get_story_levels().is_empty():
		result = BFLevel.open(BFProgress.get_story_levels()[0])
	if result != OK:
		_problems.append("no level could be opened (%s)" % error_string(result))
		_end()


func _process(_delta: float) -> void:
	if BFLevel.current == null or BF.api.flow.is_loading() or _is_ending:
		return
	_frames += 1
	if _frames < FRAMES:
		return
	if BFLevel.current.party.is_empty():
		_problems.append("no characters")
	elif BFLevel.current.party[0].global_position.y < BFLevel.current.start_position.y - 2.0:
		_problems.append("the party fell through the ground")
	_end()


func _end() -> void:
	if _is_ending:
		return
	_is_ending = true
	var counts: PackedStringArray = PackedStringArray()
	for category: StringName in [&"levels", &"worlds", &"characters", &"vehicles", &"props", &"enemies"] as Array[StringName]:
		counts.append("%d %s" % [BF.api.content.get_ids(category).size(), category])
	print("BF_CHECK ", "OK" if _problems.is_empty() else "FAILED: " + "; ".join(_problems))
	print("BF_CHECK level %s, %s" % [BFLevel.current.def.id if BFLevel.current != null and BFLevel.current.def != null else &"none", ", ".join(counts)])
	get_tree().quit(0 if _problems.is_empty() else 1)
