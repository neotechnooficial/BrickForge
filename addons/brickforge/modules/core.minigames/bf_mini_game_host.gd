@tool
class_name BFMiniGameHost
extends CanvasLayer
## Runs mini-games on top of the view of their player. Service "minigames".

## When true, every game is solved at once.
var auto_solve: bool = false

var _games: Dictionary[BFCharacter, BFMiniGame] = {}


static func get_default() -> BFMiniGameHost:
	return BF.service(&"minigames") as BFMiniGameHost


func _init() -> void:
	layer = 20


## Starts a game. [param done] is called with true or false. The character cannot move meanwhile.
func start(id: StringName, character: BFCharacter, options: Dictionary, done: Callable) -> BFMiniGame:
	var script: GDScript = BF.api.registry.get_entry(&"minigames", id)
	if script == null or _games.has(character):
		if script == null:
			BFLog.error(&"minigames", "Unknown mini-game '%s'." % id)
			done.call(false)
		return null
	var game: BFMiniGame = script.new()
	game.player = character.get_player()
	game.character = character
	game.options = options
	game.difficulty = options.get(&"difficulty", 1)
	game.random.randomize()
	if options.has(&"seed"):
		game.random.seed = int(options[&"seed"])
	_games[character] = game
	character.stop_using()
	character.mode = BFCharacter.Mode.LOCKED
	add_child(game)
	_place(game)
	game._begin()
	game.finished.connect(_on_finished.bind(id, game, done))
	BF.api.events.emit(&"minigame_started", {&"id": id, &"character": character})
	if auto_solve:
		game.solve.call_deferred()
	return game


static func is_playing(character: BFCharacter) -> bool:
	var host: BFMiniGameHost = get_default()
	return host != null and host._games.has(character)


func get_game(character: BFCharacter) -> BFMiniGame:
	return _games.get(character)


func _on_finished(success: bool, id: StringName, game: BFMiniGame, done: Callable) -> void:
	_games.erase(game.character)
	if is_instance_valid(game.character) and game.character.mode == BFCharacter.Mode.LOCKED:
		game.character.mode = BFCharacter.Mode.NORMAL
	BFAudio.get_default().play(&"build_done" if success else &"denied")
	BF.api.events.emit(&"minigame_finished", {&"id": id, &"character": game.character, &"success": success})
	game.queue_free()
	if done.is_valid():
		done.call(success)


func _process(_delta: float) -> void:
	for character: Variant in _games.keys():
		var game: BFMiniGame = _games[character]
		if not is_instance_valid(character) or not (character as BFCharacter).is_inside_tree():
			_games.erase(character)
			game.queue_free()
			continue
		_place(game)
		if game.pressed(&"special_alt") or not (character as BFCharacter).is_alive():
			game.finish(false)


func _place(game: BFMiniGame) -> void:
	var window: Vector2 = get_viewport().get_visible_rect().size
	var area: Rect2 = BF.api.camera.get_view_rect(game.player.index if game.player != null else 0)
	var factor: float = minf(window.y / 720.0, window.x * area.size.x / BFMiniGame.SIZE.x)
	game.scale = Vector2.ONE * factor
	game.position = (area.position + area.size * 0.5) * window - BFMiniGame.SIZE * factor * 0.5
