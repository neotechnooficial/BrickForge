@tool
class_name BFPickPartGame
extends BFMiniGame
## Building instructions: choose the part that is missing, before the time is over.

## Part ids to ask for, in order. Empty chooses common bricks.
var steps: PackedStringArray = PackedStringArray()
var choices: PackedStringArray = PackedStringArray()
var selected: int = 0
var step: int = 0
var seconds_left: float = 20.0


func _begin() -> void:
	steps = PackedStringArray(options.get(&"parts", []) as Array)
	var pool: PackedStringArray = PackedStringArray(["3001", "3003", "3005", "3039", "3040b", "3062b", "3024", "4589", "3941", "3455", "54200", "3710"])
	while steps.size() < 3 + difficulty:
		steps.append(pool[random.randi() % pool.size()])
	seconds_left = options.get(&"seconds", 24.0 - 4.0 * difficulty)
	_deal(pool)


func _deal(pool: PackedStringArray) -> void:
	choices = PackedStringArray([steps[step]])
	while choices.size() < 3:
		var other: String = pool[random.randi() % pool.size()]
		if other not in choices:
			choices.insert(random.randi_range(0, choices.size()), other)
	selected = 0


func _tick(delta: float) -> void:
	seconds_left -= delta
	if seconds_left <= 0.0:
		finish(false)
	selected = posmod(selected + read_step().x, choices.size())
	if pressed(&"special") or pressed(&"jump"):
		choose(selected)


func choose(index: int) -> void:
	if choices[index] != steps[step]:
		seconds_left -= 3.0
		BFAudio.get_default().play(&"denied")
		return
	BFAudio.get_default().play(&"build")
	step += 1
	if step >= steps.size():
		finish(true)
	else:
		_deal(PackedStringArray(["3001", "3003", "3005", "3039", "3040b", "3062b", "3024", "4589", "3941", "3455", "54200", "3710"]))


func _draw() -> void:
	draw_frame("Which part comes next?  %d s" % ceili(seconds_left))
	if step >= steps.size():
		return
	draw_text("Step %d of %d" % [step + 1, steps.size()], Vector2(size.x * 0.5, 62.0), 16)
	var wanted: Texture2D = BFParts.get_thumbnail(steps[step])
	if wanted != null:
		draw_texture_rect(wanted, Rect2(size.x * 0.5 - 48.0, 74.0, 96.0, 96.0), false, Color(0.45, 0.75, 1.0))
	for index: int in choices.size():
		var center: Vector2 = Vector2(size.x * (index + 0.5) / choices.size(), 244.0)
		if index == selected:
			draw_rect(Rect2(center - Vector2.ONE * 50.0, Vector2.ONE * 100.0), Color(1.0, 0.85, 0.3), false, 4.0)
		var picture: Texture2D = BFParts.get_thumbnail(choices[index])
		if picture != null:
			draw_texture_rect(picture, Rect2(center - Vector2.ONE * 44.0, Vector2.ONE * 88.0), false)
