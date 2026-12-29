@tool
extends BFModule


func _register(api: BFApi) -> void:
	api.events.declare(&"arena_finished", {&"winner": TYPE_INT})
	api.objects.register(&"core.arena", "Arena Battle", "Level", BFArena)
	api.hud.register_source(&"arena", BFArena.read_hud)
