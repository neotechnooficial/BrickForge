@tool
extends BFModule


func _register(api: BFApi) -> void:
	api.events.declare(&"ability_requested", {&"character": TYPE_OBJECT, &"ability": TYPE_OBJECT}, true)
	api.events.declare(&"ability_used", {&"character": TYPE_OBJECT, &"ability": TYPE_OBJECT})
	api.registry.register(&"body_types", &"core.minifig", BFMinifigVisual)
	api.registry.register(&"body_types", &"core.big_fig", BFBigFigVisual)
	api.registry.register(&"body_types", &"core.creature", BFCreatureVisual)
	api.registry.register(&"body_types", &"core.custom", BFCustomVisual)
	api.registry.add_category(&"animation_styles")
	for style: Array in [
		[&"core.classic", BFAnimationStyle.new()],
		[&"core.heavy", BFAnimationStyle.make("Heavy", {&"swing": 0.7, &"sway": 0.1, &"lean": 0.1})],
		[&"core.robot", BFAnimationStyle.make("Robot", {&"swing": 0.8, &"steps": 0.35})],
		[&"core.bouncy", BFAnimationStyle.make("Bouncy", {&"swing": 1.15, &"bounce": 0.16})],
		[&"core.sneaky", BFAnimationStyle.make("Sneaky", {&"swing": 0.6, &"lean": 0.35})],
		[&"core.spooky", BFAnimationStyle.make("Spooky", {&"swing": 0.35, &"arms_forward": 1.35, &"sway": 0.08})],
	]:
		api.registry.register(&"animation_styles", style[0] as StringName, style[1])
	api.registry.add_category(&"move_modes")
	api.registry.register(&"move_modes", &"core.wall_run", BFWallRunMode)
	api.registry.add_category(&"partner_behaviors")
	api.registry.register(&"partner_behaviors", &"core.helper", BFPartnerBehavior)
	api.registry.register(&"partner_behaviors", &"core.peaceful", BFPeacefulPartner)
	api.registry.register(&"partner_behaviors", &"core.fierce", BFFiercePartner)
	api.services.provide(&"movement", BFMovementController.new(), BFMovementController)
	var driver: BFPlayerDriver = BFPlayerDriver.new()
	driver.name = "PlayerDriver"
	api.host.add_child(driver)
