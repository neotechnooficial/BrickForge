@tool
extends BFModule


func _register(api: BFApi) -> void:
	api.events.declare(&"vehicle_entered", {&"vehicle": TYPE_OBJECT, &"character": TYPE_OBJECT})
	api.events.declare(&"vehicle_left", {&"vehicle": TYPE_OBJECT, &"character": TYPE_OBJECT})
	api.events.declare(&"vehicle_damaged", {&"vehicle": TYPE_OBJECT, &"hit": TYPE_OBJECT}, true)
	api.events.declare(&"vehicle_destroyed", {&"vehicle": TYPE_OBJECT})
	api.registry.register(&"vehicle_types", &"core.ground", BFGroundMotion)
	api.registry.register(&"vehicle_types", &"core.walker", BFWalkerMotion)
	api.registry.register(&"vehicle_types", &"core.air", BFAirMotion)
	api.registry.register(&"vehicle_types", &"core.space", BFSpaceMotion)
	api.registry.register(&"vehicle_types", &"core.water", BFWaterMotion)
	api.registry.register(&"vehicle_types", &"core.mount", BFMountMotion)
	api.objects.register(&"core.vehicle", "Vehicle", "Vehicles", BFVehicle)
	api.objects.register(&"core.summon_pad", "Summon Pad", "Vehicles", BFSummonPad)
	api.objects.register(&"core.vehicle_rail", "Vehicle Rail", "Vehicles", BFVehicleRail)
	api.events.subscribe(&"level_started", _on_level_started)
	api.events.subscribe(&"player_joined", _on_player_joined)


## Sections with a vehicle start with everybody seated.
func _on_level_started(event: BFEvent) -> void:
	var level: BFLevel = event.data[&"level"]
	if level.data.vehicle.is_empty():
		return
	for player: BFPlayer in BF.api.players.get_players():
		_give_vehicle(level, player)


func _on_player_joined(event: BFEvent) -> void:
	var level: BFLevel = BFLevel.current
	if level == null or level.data == null or level.data.vehicle.is_empty() or level.session == null:
		return
	# The level hands out characters first.
	_give_vehicle.call_deferred(level, event.data[&"player"] as BFPlayer)


func _give_vehicle(level: BFLevel, player: BFPlayer) -> void:
	var character: BFCharacter = player.active_character as BFCharacter
	if character == null:
		return
	if character.riding != null:
		(character.riding as BFVehicle).leave(character, true)
	var place: Vector3 = level.start_position + Vector3(player.index * 4.0, 0.3, 0.0)
	var vehicle: BFVehicle = level.spawn_object(BFObjectData.make(&"core.vehicle", "player_vehicle_%d" % player.index, place, {
		&"vehicle": level.data.vehicle, &"can_leave": level.data.can_leave_vehicle,
	}, 180.0)) as BFVehicle
	if vehicle != null and vehicle.def != null:
		vehicle.board(character)
