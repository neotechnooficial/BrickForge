extends BFModule


func _register(api: BFApi) -> void:
	api.registry.register(&"abilities", &"fixture.base", 1)
