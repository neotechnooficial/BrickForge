extends BFModule


func _register(api: BFApi) -> void:
	if api.registry.has_entry(&"abilities", &"fixture.base"):
		api.registry.register(&"abilities", &"fixture.seen", "base was ready")
