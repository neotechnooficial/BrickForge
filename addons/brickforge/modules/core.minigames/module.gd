@tool
extends BFModule


func _register(api: BFApi) -> void:
	api.events.declare(&"minigame_started", {&"id": TYPE_STRING_NAME, &"character": TYPE_OBJECT})
	api.events.declare(&"minigame_finished", {&"id": TYPE_STRING_NAME, &"character": TYPE_OBJECT, &"success": TYPE_BOOL})
	for entry: Array in [
		["core.maze", BFMazeGame], ["core.pipes", BFPipesGame], ["core.symbols", BFSymbolsGame],
		["core.rhythm", BFRhythmGame], ["core.quick_time", BFQuickTimeGame], ["core.pick_part", BFPickPartGame],
	]:
		api.registry.register(&"minigames", StringName(str(entry[0])), entry[1])
	var host: BFMiniGameHost = BFMiniGameHost.new()
	host.name = "MiniGames"
	api.host.add_child(host)
	api.services.provide(&"minigames", host, BFMiniGameHost)
