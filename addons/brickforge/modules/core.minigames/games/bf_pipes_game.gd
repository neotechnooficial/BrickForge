@tool
class_name BFPipesGame
extends BFMiniGame
## Turn the pieces until the line connects left and right.

## Directions that a piece connects, per column. 0 is horizontal.
var turns: Array[int] = []
var goals: Array[int] = []
var selected: int = 0


func _begin() -> void:
	for index: int in 2 + difficulty * 2:
		goals.append(0)
		turns.append(random.randi_range(1, 3))


func _tick(_delta: float) -> void:
	var step: Vector2i = read_step()
	selected = posmod(selected + step.x, turns.size())
	if pressed(&"special") or pressed(&"jump") or step.y != 0:
		turn(selected)


func turn(index: int) -> void:
	turns[index] = (turns[index] + 1) % 4
	BFAudio.get_default().play(&"build")
	# A straight piece looks the same after half a turn.
	for piece: int in turns.size():
		if turns[piece] % 2 != 0:
			return
	finish(true)


func _draw() -> void:
	draw_frame("Connect the line")
	var cell: float = (size.x - 60.0) / turns.size()
	for index: int in turns.size():
		var center: Vector2 = Vector2(30.0 + cell * (index + 0.5), size.y * 0.55)
		var arm: Vector2 = Vector2.RIGHT.rotated(turns[index] * PI * 0.5) * cell * 0.44
		draw_rect(Rect2(center - Vector2.ONE * cell * 0.46, Vector2.ONE * cell * 0.92), Color(1.0, 0.85, 0.3) if index == selected else Color(0.3, 0.4, 0.55), false, 4.0)
		draw_line(center - arm, center + arm, Color(0.4, 1.0, 0.6) if turns[index] % 2 == 0 else Color(1.0, 0.45, 0.35), 12.0)
	draw_text("Special: turn", Vector2(size.x * 0.5, size.y - 24.0), 16)
