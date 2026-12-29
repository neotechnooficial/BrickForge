@tool
class_name BFTimeline
extends Control
## Tracks and clips of a cutscene. Drag clips to move them, their right edge to change the length.

signal clip_selected(track: BFCutsceneTrack, clip: BFCutsceneClip)
signal clip_changed(clip: BFCutsceneClip, start: float, seconds: float)
signal time_chosen(time: float)
signal add_requested(track: BFCutsceneTrack, time: float)

const RULER: float = 24.0
const ROW: float = 34.0
const NAMES: float = 130.0
const COLORS: Dictionary[String, Color] = {
	"camera": Color("4db8ff"), "actor": Color("7de07d"), "prop": Color("c9a26a"), "subtitle": Color("f2e6a0"), "sound": Color("ff9ecd"),
	"music": Color("b48cff"), "fade": Color("9aa4b0"), "effect": Color("ff9a4a"), "event": Color("ff5a5a"),
}

var cutscene: BFCutscene
var time: float = 0.0
var selected: BFCutsceneClip
var pixels_per_second: float = 70.0

var _drag: int = -1
var _drag_x: float = 0.0
var _old: Vector2


func show_cutscene(data: BFCutscene) -> void:
	cutscene = data
	custom_minimum_size = Vector2(NAMES + (data.get_length() + 4.0) * pixels_per_second, RULER + data.tracks.size() * ROW + 8.0)
	queue_redraw()


func to_x(at: float) -> float:
	return NAMES + at * pixels_per_second


func to_time(x: float) -> float:
	return maxf((x - NAMES) / pixels_per_second, 0.0)


func get_clip_rect(row: int, clip: BFCutsceneClip) -> Rect2:
	return Rect2(to_x(clip.start), RULER + row * ROW + 3.0, clip.seconds * pixels_per_second, ROW - 6.0)


func _draw() -> void:
	if cutscene == null:
		return
	var font: Font = get_theme_default_font()
	draw_rect(Rect2(Vector2.ZERO, size), Color("1b1e24"))
	for second: int in ceili((size.x - NAMES) / pixels_per_second):
		draw_line(Vector2(to_x(second), 0.0), Vector2(to_x(second), size.y), Color(1.0, 1.0, 1.0, 0.08))
		draw_string(font, Vector2(to_x(second) + 3.0, 16.0), "%ds" % second, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 1.0, 1.0, 0.6))
	for row: int in cutscene.tracks.size():
		var track: BFCutsceneTrack = cutscene.tracks[row]
		var tint: Color = COLORS.get(track.kind, Color.WHITE)
		draw_rect(Rect2(0.0, RULER + row * ROW, size.x, ROW - 1.0), Color(1.0, 1.0, 1.0, 0.04))
		draw_string(font, Vector2(6.0, RULER + row * ROW + 21.0), track.title, HORIZONTAL_ALIGNMENT_LEFT, NAMES - 10.0, 13, tint)
		for clip: BFCutsceneClip in track.clips:
			var box: Rect2 = get_clip_rect(row, clip)
			draw_rect(box, Color(tint, 0.75))
			draw_rect(box, Color.WHITE if clip == selected else Color(0.0, 0.0, 0.0, 0.6), false, 2.0 if clip == selected else 1.0)
			draw_string(font, box.position + Vector2(5.0, 18.0), describe(track, clip), HORIZONTAL_ALIGNMENT_LEFT, maxf(box.size.x - 8.0, 1.0), 12, Color.BLACK)
	draw_line(Vector2(to_x(time), 0.0), Vector2(to_x(time), size.y), Color("ff4a4a"), 2.0)


static func describe(track: BFCutsceneTrack, clip: BFCutsceneClip) -> String:
	match track.kind:
		"actor":
			return String(clip.animation) if not clip.animation.is_empty() else ("walk" if not clip.from.is_equal_approx(clip.to) else "stand")
		"subtitle":
			return clip.text
		"sound":
			return String(clip.sound)
		"music":
			return String(clip.music)
		"effect":
			return clip.effect
		"event":
			return "%s %s%s" % [clip.object, clip.action if not clip.object.is_empty() else &"", clip.signal_name]
		"camera":
			return "→ %s" % clip.follow if not clip.follow.is_empty() else "shot"
	return track.kind


func _gui_input(event: InputEvent) -> void:
	if cutscene == null:
		return
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.button_index == MOUSE_BUTTON_LEFT:
		if click.pressed:
			_press(click)
		else:
			_release()
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null and _drag >= 0:
		drag_to(motion.position.x)


func _press(click: InputEventMouseButton) -> void:
	var row: int = floori((click.position.y - RULER) / ROW)
	if row < 0 or row >= cutscene.tracks.size():
		_drag = 0
		drag_to(click.position.x)
		return
	var track: BFCutsceneTrack = cutscene.tracks[row]
	for clip: BFCutsceneClip in track.clips:
		var box: Rect2 = get_clip_rect(row, clip)
		if box.has_point(click.position):
			selected = clip
			_drag = 2 if click.position.x > box.end.x - 7.0 else 1
			_drag_x = click.position.x
			_old = Vector2(clip.start, clip.seconds)
			clip_selected.emit(track, clip)
			queue_redraw()
			return
	if click.double_click:
		add_requested.emit(track, snappedf(to_time(click.position.x), 0.1))
		return
	selected = null
	clip_selected.emit(track, null)
	queue_redraw()


func drag_to(x: float) -> void:
	var step: float = (x - _drag_x) / pixels_per_second
	match _drag:
		0:
			time = to_time(x)
			time_chosen.emit(time)
		1:
			selected.start = maxf(snappedf(_old.x + step, 0.05), 0.0)
		2:
			selected.seconds = maxf(snappedf(_old.y + step, 0.05), 0.1)
	queue_redraw()


func _release() -> void:
	if _drag > 0:
		var now: Vector2 = Vector2(selected.start, selected.seconds)
		if now != _old:
			selected.start = _old.x
			selected.seconds = _old.y
			clip_changed.emit(selected, now.x, now.y)
	_drag = -1
