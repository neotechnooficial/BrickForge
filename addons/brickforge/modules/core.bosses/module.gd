@tool
extends BFModule


func _register(api: BFApi) -> void:
	api.registry.add_category(&"boss_behaviors")
	api.events.declare(&"boss_started", {&"boss": TYPE_OBJECT, &"id": TYPE_STRING_NAME})
	api.events.declare(&"boss_phase_changed", {&"boss": TYPE_OBJECT, &"phase": TYPE_INT})
	api.events.declare(&"boss_defeated", {&"boss": TYPE_OBJECT, &"id": TYPE_STRING_NAME})
	api.objects.register(&"core.boss", "Boss", "Enemies", BFBoss)
	api.objects.register(&"core.cannon", "Cannon", "Enemies", BFCannon)
	api.hud.register_source(&"boss", BFBoss.read_hud)
