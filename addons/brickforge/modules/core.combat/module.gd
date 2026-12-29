@tool
extends BFModule


func _register(api: BFApi) -> void:
	api.registry.add_category(&"melee_styles")
	for style: Array in [
		[&"core.sword", BFMeleeStyle.new()],
		[&"core.fists", BFMeleeStyle.make("Fists", [&"punch_right", &"punch_left", &"attack_3"], {&"seconds": 0.24, &"pause": 0.2, &"strike_after": 0.06, &"reach": 0.85})],
		[&"core.spear", BFMeleeStyle.make("Spear", [&"stab", &"stab", &"attack_2"], {&"reach": 1.4, &"lunge": 3.0})],
		[&"core.hammer", BFMeleeStyle.make("Hammer", [&"overhead", &"overhead"], {&"seconds": 0.55, &"pause": 0.5, &"strike_after": 0.24, &"heavy_factor": 2.5, &"knockback": 6.0, &"heavy_knockback": 11.0})],
		[&"core.spin", BFMeleeStyle.make("Spin", [&"attack_2", &"spin"], {&"seconds": 0.4, &"pause": 0.34, &"hits_around": true})],
		[&"core.kicks", BFMeleeStyle.make("Kicks", [&"kick", &"punch_right", &"flip"], {&"seconds": 0.28, &"pause": 0.24, &"heavy_knockback": 9.0})],
	]:
		api.registry.register(&"melee_styles", style[0] as StringName, style[1])
	api.registry.add_category(&"damage_types")
	for type: Array in [
		[&"ice", BFDamageType.make("Ice", Color("9fe8ff"), {&"stun_seconds": 2.0, &"freezes": true})],
		[&"heat", BFDamageType.make("Fire", Color("ff7a1a"), {&"tick_damage": 1, &"ticks": 2})],
		[&"electric", BFDamageType.make("Electric", Color("ffe95a"), {&"stun_seconds": 1.2})],
		[&"slime", BFDamageType.make("Slime", Color("7ad83a"), {&"slow_factor": 0.45, &"slow_seconds": 2.5})],
		[&"magic", BFDamageType.make("Magic", Color("c06cff"), {&"slow_factor": 0.6, &"slow_seconds": 1.0})],
	]:
		api.registry.register(&"damage_types", type[0] as StringName, type[1])
	api.events.declare(&"team_up_attack", {&"character": TYPE_OBJECT, &"partner": TYPE_OBJECT})
	api.events.declare(&"finisher_performed", {&"character": TYPE_OBJECT, &"target": TYPE_OBJECT})
	api.events.declare(&"lives_changed", {&"lives": TYPE_INT})
	api.events.declare(&"out_of_lives", {}, true)
	api.events.declare(&"character_damaged", {&"character": TYPE_OBJECT, &"hit": TYPE_OBJECT}, true)
	api.events.declare(&"character_defeated", {&"character": TYPE_OBJECT, &"hit": TYPE_OBJECT})
	api.events.declare(&"character_respawned", {&"character": TYPE_OBJECT})
	api.events.declare(&"character_downed", {&"character": TYPE_OBJECT, &"hit": TYPE_OBJECT}, true)
	api.events.declare(&"character_revived", {&"character": TYPE_OBJECT, &"helper": TYPE_OBJECT})
	api.events.declare(&"player_death_penalty", {&"character": TYPE_OBJECT, &"fraction": TYPE_FLOAT, &"maximum": TYPE_INT}, true)
	api.events.declare(&"player_penalty_applied", {&"character": TYPE_OBJECT, &"fraction": TYPE_FLOAT, &"maximum": TYPE_INT})
	api.services.provide(&"combat", BFCombatSystem.new(), BFCombatSystem)
	api.services.provide(&"health_model", BFHealthModel.make_for(api.config), BFHealthModel)
	api.services.provide(&"death_policy", BFDeathPolicy.new(), BFDeathPolicy)
