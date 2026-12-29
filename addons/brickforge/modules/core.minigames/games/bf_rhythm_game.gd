@tool
class_name BFRhythmGame
extends BFMiniGame
## Press the button when the marker reaches the line.

const WINDOW: float = 0.16
const LANES: Array[StringName] = [&"attack", &"special", &"jump"]

## [seconds, lane]
var notes: Array[Array] = []
var clock: float = -1.0
var hits: int = 0
var misses: int = 0
var _total: int = 0


func _begin() -> void:
	_total = 4 + difficulty * 3
	for index: int in _total:
		notes.append([1.0 + index * (0.9 - 0.12 * difficulty), random.randi() % LANES.size()])


func _tick(delta: float) -> void:
	clock += delta
	for lane: int in LANES.size():
		if pressed(LANES[lane]):
			hit(lane)
	while not notes.is_empty() and float(notes[0][0]) < clock - WINDOW:
		notes.pop_front()
		misses += 1
	if notes.is_empty():
		finish(hits >= ceili(_total * 0.6))


func hit(lane: int) -> void:
	if not notes.is_empty() and int(notes[0][1]) == lane and absf(float(notes[0][0]) - clock) <= WINDOW:
		notes.pop_front()
		hits += 1
		BFAudio.get_default().play(&"stud", 1.0 + 0.2 * lane)


func _draw() -> void:
	draw_frame("Play the tune")
	var line: float = size.y - 60.0
	draw_line(Vector2(40.0, line), Vector2(size.x - 40.0, line), Color.WHITE, 4.0)
	for note: Array in notes:
		var ahead: float = float(note[0]) - clock
		if ahead < 1.6:
			draw_circle(Vector2(size.x * (int(note[1]) + 0.5) / LANES.size(), line - ahead * 140.0), 18.0, [Color(0.3, 0.6, 1.0), Color(1.0, 0.4, 0.4), Color(0.4, 0.9, 0.5)][note[1]] as Color)
	for lane: int in LANES.size():
		draw_text(["Attack", "Special", "Jump"][lane] as String, Vector2(size.x * (lane + 0.5) / LANES.size(), size.y - 26.0), 16)
