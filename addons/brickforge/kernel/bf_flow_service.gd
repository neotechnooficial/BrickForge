class_name BFFlowService
extends Node
## Moves the game between screens and loads scenes behind a loading screen. Autoload: BFFlow.

enum State { BOOT, TITLE, SAVE_SELECT, HUB, LEVEL, RESULTS }

const PAUSE_REASON: StringName = &"scene_loading"

var state: State = State.BOOT
## Data for the current scene, for example {"level": &"l01", "free_play": true}.
var context: Dictionary = {}

## Makes the picture shown while loading. The HUD module sets it. Empty shows a plain bar.
var make_loading_screen: Callable
var loading_progress: float = 0.0

var _events: BFEventBus
var _time: BFTimeService
var _loading_path: String = ""
var _next_state: State = State.BOOT
var _next_context: Dictionary = {}
var _overlay: CanvasLayer
var _progress_bar: ProgressBar
var _custom_screen: Control


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


# Godot switches processing on before _ready(), so switching it off in _init() has no effect.
func _ready() -> void:
	set_process(false)


func setup(events: BFEventBus, time: BFTimeService) -> void:
	_events = events
	_time = time
	events.declare(&"scene_change_requested", {&"path": TYPE_STRING, &"state": TYPE_INT, &"context": TYPE_DICTIONARY}, true)
	events.declare(&"scene_changed", {&"path": TYPE_STRING, &"state": TYPE_INT, &"context": TYPE_DICTIONARY})
	events.declare(&"scene_change_failed", {&"path": TYPE_STRING})


func is_loading() -> bool:
	return not _loading_path.is_empty()


## Starts loading a scene. Listen to "scene_changed" to know when it is ready.
func go_to(path: String, new_state: State, new_context: Dictionary = {}) -> Error:
	if is_loading():
		return ERR_BUSY
	if not ResourceLoader.exists(path, "PackedScene"):
		BFLog.error(&"flow", "Scene not found: %s" % path)
		return ERR_FILE_NOT_FOUND
	var payload: Dictionary = {&"path": path, &"state": new_state, &"context": new_context}
	if _events.emit(&"scene_change_requested", payload).is_cancelled():
		return ERR_SKIP
	var result: Error = ResourceLoader.load_threaded_request(path, "PackedScene")
	if result != OK:
		return result
	_loading_path = path
	_next_state = new_state
	_next_context = new_context
	_time.pause(PAUSE_REASON)
	_show_overlay()
	set_process(true)
	return OK


func _process(_delta: float) -> void:
	var progress: Array = []
	match ResourceLoader.load_threaded_get_status(_loading_path, progress):
		ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			loading_progress = progress[0]
			_progress_bar.value = loading_progress
		ResourceLoader.THREAD_LOAD_LOADED:
			var scene: PackedScene = ResourceLoader.load_threaded_get(_loading_path) as PackedScene
			_finish(scene)
		_:
			_finish(null)


func _finish(scene: PackedScene) -> void:
	var path: String = _loading_path
	set_process(false)
	if scene == null or get_tree().change_scene_to_packed(scene) != OK:
		_end_loading()
		BFLog.error(&"flow", "Scene could not be loaded: %s" % path)
		_events.emit(&"scene_change_failed", {&"path": path})
		return
	# Set first, so the new scene can read them in _ready().
	state = _next_state
	context = _next_context
	await get_tree().scene_changed
	_end_loading()
	_events.emit(&"scene_changed", {&"path": path, &"state": state, &"context": context})


func _end_loading() -> void:
	_loading_path = ""
	_time.resume(PAUSE_REASON)
	_overlay.hide()
	if _custom_screen != null:
		_custom_screen.queue_free()
		_custom_screen = null


func _show_overlay() -> void:
	if _overlay == null:
		_overlay = CanvasLayer.new()
		_overlay.layer = 100
		var background: ColorRect = ColorRect.new()
		background.color = Color(0.07, 0.08, 0.11)
		background.set_anchors_preset(Control.PRESET_FULL_RECT)
		_overlay.add_child(background)
		_progress_bar = ProgressBar.new()
		_progress_bar.max_value = 1.0
		_progress_bar.show_percentage = false
		_progress_bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE, 48)
		_overlay.add_child(_progress_bar)
		add_child(_overlay)
	_progress_bar.value = 0.0
	_overlay.show()
	loading_progress = 0.0
	_custom_screen = make_loading_screen.call() as Control if make_loading_screen.is_valid() else null
	_progress_bar.visible = _custom_screen == null
	if _custom_screen != null:
		_overlay.add_child(_custom_screen)
