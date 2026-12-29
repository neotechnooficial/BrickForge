@tool
class_name BFQuickTimeGame
extends BFMiniGame
## Press the shown buttons in time.

const ACTIONS: Array[StringName] = [&"attack", &"special", &"jump"]

var sequence: Array[StringName] = []
var seconds_left: float = 1.6
var _limit: float = 1.6


func _begin() -> void:
	_limit = maxf(options.get(&"seconds", 2.0 - 0.3 * difficulty) as float, 0.4)
	seconds_left = _limit + 0.6
	for index: int in int(options.get(&"count", 2 + difficulty)):
		sequence.append(ACTIONS[random.randi() % ACTIONS.size()])


func _tick(delta: float) -> void:
	seconds_left -= delta
	if seconds_left <= 0.0:
		finish(false)
		return
	for action: StringName in ACTIONS:
		if pressed(action):
			press(action)
			return


func press(action: StringName) -> void:
	if action != sequence[0]:
		finish(false)
		return
	sequence.pop_front()
	seconds_left = _limit
	BFAudio.get_default().play(&"hit")
	if sequence.is_empty():
		finish(true)


func _draw() -> void:
	draw_circle(size * 0.5, 74.0, Color(0.05, 0.08, 0.14, 0.9))
	draw_arc(size * 0.5, 80.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(seconds_left / _limit, 0.0, 1.0), 48, Color(1.0, 0.85, 0.3), 10.0)
	if not sequence.is_empty():
		draw_text(String(sequence[0]).capitalize(), size * 0.5, 30)
