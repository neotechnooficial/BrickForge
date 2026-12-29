@tool
class_name BFSymbolsGame
extends BFMiniGame
## Translation: find the symbol that is shown above. Three rounds.

const SYMBOLS: int = 8

var wanted: int = 0
var choices: Array[int] = []
var selected: int = 0
var rounds_left: int = 3


func _begin() -> void:
	rounds_left = 2 + difficulty
	_deal()


func _deal() -> void:
	var all: Array = range(SYMBOLS)
	for index: int in range(all.size() - 1, 0, -1):
		var other: int = random.randi_range(0, index)
		var kept: int = all[index]
		all[index] = all[other]
		all[other] = kept
	choices.assign(all.slice(0, 4))
	wanted = choices[random.randi() % 4]
	selected = 0


func _tick(_delta: float) -> void:
	selected = posmod(selected + read_step().x, choices.size())
	if pressed(&"special") or pressed(&"jump"):
		choose(selected)


func choose(index: int) -> void:
	if choices[index] != wanted:
		BFAudio.get_default().play(&"denied")
		rounds_left = 2 + difficulty
	else:
		BFAudio.get_default().play(&"build")
		rounds_left -= 1
		if rounds_left == 0:
			finish(true)
			return
	_deal()


func _draw() -> void:
	draw_frame("Find the same symbol (%d left)" % rounds_left)
	_symbol(wanted, Vector2(size.x * 0.5, 110.0), 38.0, Color(1.0, 0.85, 0.3))
	for index: int in choices.size():
		var center: Vector2 = Vector2(size.x * (index + 0.5) / choices.size(), 230.0)
		if index == selected:
			draw_rect(Rect2(center - Vector2.ONE * 46.0, Vector2.ONE * 92.0), Color(1.0, 0.85, 0.3), false, 4.0)
		_symbol(choices[index], center, 30.0, Color.WHITE)


## Every symbol is a different set of spokes and shapes.
func _symbol(id: int, center: Vector2, radius: float, color: Color) -> void:
	var points: PackedVector2Array = PackedVector2Array()
	var corners: int = 3 + id % 4
	for corner: int in corners + 1:
		points.append(center + Vector2.UP.rotated(TAU * corner / corners) * radius)
	draw_polyline(points, color, 4.0)
	if id >= 4:
		draw_line(center - Vector2(radius * 0.5, 0.0), center + Vector2(radius * 0.5, 0.0), color, 4.0)
	if id % 2 == 1:
		draw_circle(center, radius * 0.2, color)
