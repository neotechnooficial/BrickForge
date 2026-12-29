@tool
class_name BFMazeGame
extends BFMiniGame
## Hacking: guide the dot through a maze.

var cells: Vector2i = Vector2i(7, 5)
var place: Vector2i = Vector2i.ZERO
## Cell -> open neighbor directions.
var links: Dictionary[Vector2i, Array] = {}


func _begin() -> void:
	cells = Vector2i(5 + difficulty * 2, 3 + difficulty)
	var stack: Array[Vector2i] = [Vector2i.ZERO]
	links[Vector2i.ZERO] = []
	while not stack.is_empty():
		var here: Vector2i = stack[-1]
		var choices: Array[Vector2i] = []
		for direction: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN] as Array[Vector2i]:
			var next: Vector2i = here + direction
			if Rect2i(Vector2i.ZERO, cells).has_point(next) and not links.has(next):
				choices.append(direction)
		if choices.is_empty():
			stack.pop_back()
			continue
		var chosen: Vector2i = choices[random.randi() % choices.size()]
		links[here].append(chosen)
		links[here + chosen] = [-chosen]
		stack.append(here + chosen)


func _tick(_delta: float) -> void:
	var step: Vector2i = read_step()
	if step != Vector2i.ZERO:
		move(step)


func move(step: Vector2i) -> void:
	if step in links[place]:
		place += step
		BFAudio.get_default().play(&"stud", 1.2)
		if place == cells - Vector2i.ONE:
			finish(true)


func _draw() -> void:
	draw_frame("Hack the terminal")
	var cell: float = minf((size.x - 40.0) / cells.x, (size.y - 70.0) / cells.y)
	var origin: Vector2 = Vector2((size.x - cell * cells.x) * 0.5, 54.0)
	for here: Vector2i in links:
		var corner: Vector2 = origin + Vector2(here) * cell
		for wall: Array in [[Vector2i.LEFT, Vector2(0, 0), Vector2(0, 1)], [Vector2i.RIGHT, Vector2(1, 0), Vector2(1, 1)], [Vector2i.UP, Vector2(0, 0), Vector2(1, 0)], [Vector2i.DOWN, Vector2(0, 1), Vector2(1, 1)]]:
			if wall[0] not in links[here]:
				draw_line(corner + (wall[1] as Vector2) * cell, corner + (wall[2] as Vector2) * cell, Color(0.3, 0.75, 1.0), 3.0)
	draw_circle(origin + (Vector2(cells) - Vector2.ONE * 0.5) * cell, cell * 0.3, Color(0.4, 1.0, 0.5))
	draw_circle(origin + (Vector2(place) + Vector2.ONE * 0.5) * cell, cell * 0.24, Color(1.0, 0.85, 0.3))
