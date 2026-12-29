class_name BFTimeService
extends Node
## Pause, slow motion and time scale per group. Autoload: BFTime.

var _events: BFEventBus
var _group_scales: Dictionary[StringName, float] = {}
var _pause_reasons: Dictionary[StringName, bool] = {}
var _slow_motion_ends_at: int = 0


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func setup(events: BFEventBus) -> void:
	_events = events
	events.declare(&"pause_changed", {&"paused": TYPE_BOOL})


func _process(_delta: float) -> void:
	if _slow_motion_ends_at > 0 and Time.get_ticks_msec() >= _slow_motion_ends_at:
		stop_slow_motion()


## Group members multiply their delta with this. 0 freezes a group (for example "enemies").
func set_group_scale(group: StringName, scale: float) -> void:
	_group_scales[group] = maxf(scale, 0.0)


func get_group_scale(group: StringName) -> float:
	return _group_scales.get(group, 1.0)


func scaled_delta(group: StringName, delta: float) -> float:
	return delta * get_group_scale(group)


## The game stays paused until every reason is resumed, so a menu and a cutscene cannot fight.
func pause(reason: StringName) -> void:
	_pause_reasons[reason] = true
	_apply_pause()


func resume(reason: StringName) -> void:
	_pause_reasons.erase(reason)
	_apply_pause()


func is_paused() -> bool:
	return not _pause_reasons.is_empty()


## Slows the whole game. [param real_seconds] is measured in real time.
func slow_motion(scale: float, real_seconds: float) -> void:
	Engine.time_scale = clampf(scale, 0.01, 1.0)
	_slow_motion_ends_at = Time.get_ticks_msec() + int(real_seconds * 1000.0)


func stop_slow_motion() -> void:
	Engine.time_scale = 1.0
	_slow_motion_ends_at = 0


func _apply_pause() -> void:
	var paused: bool = is_paused()
	if get_tree().paused == paused:
		return
	get_tree().paused = paused
	if _events != null:
		_events.emit(&"pause_changed", {&"paused": paused})
