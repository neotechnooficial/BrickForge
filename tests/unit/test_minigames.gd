extends GutTest


func _start(script: GDScript, options: Dictionary = {}) -> BFMiniGame:
	BF.api = (BFKernel as BFKernelService).api
	var game: BFMiniGame = script.new()
	game.options = options
	game.random.seed = 5
	add_child_autofree(game)
	watch_signals(game)
	game._begin()
	return game


func test_maze_is_solvable() -> void:
	var game: BFMazeGame = _start(BFMazeGame) as BFMazeGame
	# Breadth-first search for the way out.
	var came_from: Dictionary[Vector2i, Vector2i] = {Vector2i.ZERO: Vector2i.ZERO}
	var waiting: Array[Vector2i] = [Vector2i.ZERO]
	while not waiting.is_empty():
		var here: Vector2i = waiting.pop_front()
		for step: Vector2i in game.links[here]:
			if not came_from.has(here + step):
				came_from[here + step] = here
				waiting.append(here + step)
	assert_eq(came_from.size(), game.cells.x * game.cells.y, "every cell can be reached")
	var path: Array[Vector2i] = [game.cells - Vector2i.ONE]
	while path[0] != Vector2i.ZERO:
		path.push_front(came_from[path[0]])
	for index: int in range(1, path.size()):
		game.move(path[index] - path[index - 1])
	assert_signal_emitted_with_parameters(game, "finished", [true])


func test_pipes() -> void:
	var game: BFPipesGame = _start(BFPipesGame) as BFPipesGame
	for index: int in game.turns.size():
		while game.turns[index] % 2 != 0:
			game.turn(index)
	game.turn(0)
	if not game.is_done:
		game.turn(0)
	assert_signal_emitted_with_parameters(game, "finished", [true])


func test_symbols_start_over_after_a_mistake() -> void:
	var game: BFSymbolsGame = _start(BFSymbolsGame) as BFSymbolsGame
	game.choose(game.choices.find(game.wanted))
	assert_eq(game.rounds_left, 2)
	game.choose((game.choices.find(game.wanted) + 1) % 4)
	assert_eq(game.rounds_left, 3)
	for round: int in 3:
		game.choose(game.choices.find(game.wanted))
	assert_signal_emitted_with_parameters(game, "finished", [true])


func test_quick_time() -> void:
	var game: BFQuickTimeGame = _start(BFQuickTimeGame, {&"count": 3}) as BFQuickTimeGame
	for index: int in 3:
		game.press(game.sequence[0])
	assert_signal_emitted_with_parameters(game, "finished", [true])
	var slow: BFQuickTimeGame = _start(BFQuickTimeGame) as BFQuickTimeGame
	slow._tick(10.0)
	assert_signal_emitted_with_parameters(slow, "finished", [false])


func test_rhythm() -> void:
	var game: BFRhythmGame = _start(BFRhythmGame) as BFRhythmGame
	while not game.is_done:
		if not game.notes.is_empty() and float(game.notes[0][0]) <= game.clock:
			game.hit(int(game.notes[0][1]))
		game._tick(0.02)
	assert_signal_emitted_with_parameters(game, "finished", [true])


func test_pick_part() -> void:
	var game: BFPickPartGame = _start(BFPickPartGame) as BFPickPartGame
	var before: float = game.seconds_left
	game.choose((game.choices.find(game.steps[0]) + 1) % 3)
	assert_almost_eq(game.seconds_left, before - 3.0, 0.01, "a mistake costs time")
	while not game.is_done:
		game.choose(game.choices.find(game.steps[game.step]))
	assert_signal_emitted_with_parameters(game, "finished", [true])
