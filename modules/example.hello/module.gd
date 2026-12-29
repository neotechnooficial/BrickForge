@tool
extends BFModule
## Logs a greeting and counts how often the game was started in this save.

var _settings: ExampleHelloSettings


func _register(api: BFApi) -> void:
	_settings = api.get_module_settings(self) as ExampleHelloSettings
	api.save.register_section(&"example.hello", 1, {"loads": 0})
	api.events.subscribe(&"kernel_booted", _on_kernel_booted)
	api.events.subscribe(&"game_loaded", _on_game_loaded.bind(api))


func _on_kernel_booted(_event: BFEvent) -> void:
	BFLog.info(manifest.id, _settings.greeting)


func _on_game_loaded(_event: BFEvent, api: BFApi) -> void:
	api.save.get_section(&"example.hello")["loads"] += 1
