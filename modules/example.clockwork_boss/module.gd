@tool
extends BFModule


func _register(api: BFApi) -> void:
	ExampleClockworkBehavior.settings = api.get_module_settings(self) as ExampleClockworkSettings
	api.registry.register(&"boss_behaviors", &"example.clockwork_boss", ExampleClockworkBehavior)
	api.objects.register(&"example.clockwork_boss.gear", "Boss Gear", "Enemies", ExampleBossGear)
	api.events.declare(&"example.clockwork_boss.gear_stopped", {&"boss": TYPE_OBJECT, &"left": TYPE_INT})
	api.logic.register_node(&"example.clockwork_boss.gears_stopped", "When Boss Gears Stop", "Events", preload("nodes/gears_stopped.gd"))
	api.logic.register_node(&"example.clockwork_boss.wind_up", "Wind Up the Boss", "Actions", preload("nodes/wind_up.gd"))
	# Ready to use: place a Boss in the Level Editor and choose clockwork_king.
	api.content.add(&"bosses", load(path("data/clockwork_king.tres")) as Resource)
