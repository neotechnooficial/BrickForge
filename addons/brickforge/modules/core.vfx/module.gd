@tool
extends BFModule


func _register(api: BFApi) -> void:
	var vfx: BFVfx = BFVfx.new()
	vfx.name = "Vfx"
	api.host.add_child(vfx)
	api.services.provide(&"vfx", vfx, BFVfx)
	api.events.subscribe(&"scene_change_requested", func(_event: BFEvent) -> void: vfx.clear(), -100)
