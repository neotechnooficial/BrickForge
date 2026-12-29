extends GutTest
## Driving, flying, boats, rails, weapons, wrecks and riders.

var _bot: BFBot
var _level: BFLevel
var _data: BFLevelData


func before_each() -> void:
	BF.api = (BFKernel as BFKernelService).api
	BF.api.save.new_game(0)
	BF.api.players.join(BFPlayer.KEYBOARD)
	_bot = BFBot.new(get_tree())
	_data = BFTestLevel.data()
	_data.objects[0].properties[&"size"] = Vector3(200, 0.48, 200)
	BFTestLevel.character(&"t_driver")
	BFTestLevel.character(&"t_friend")


func after_each() -> void:
	if is_instance_valid(_level):
		_level.free()
	BFTestLevel.forget([&"t_driver", &"t_friend"] as Array[StringName])
	for id: StringName in BF.api.content.get_ids(&"vehicles"):
		if String(id).begins_with("t_"):
			BF.api.content.remove(&"vehicles", id)
	await _bot.stop()
	BF.api.save.current_slot = -1


func _define(id: StringName, type: StringName, values: Dictionary = {}) -> BFVehicleDef:
	var def: BFVehicleDef = BFVehicleDef.new()
	def.id = id
	def.type = type
	for key: StringName in values:
		def.set(key, values[key])
	BF.api.content.add(&"vehicles", def)
	return def


func _open(cast: Array[StringName] = [&"t_driver", &"t_friend"]) -> void:
	_level = BFTestLevel.open(get_tree(), _data, cast)
	await _bot.frames(20)


func _vehicle(object_name: StringName) -> BFVehicle:
	return _level.find_object(object_name) as BFVehicle


func _enter(object_name: StringName) -> BFVehicle:
	await _bot.walk_to(_vehicle(object_name).body.global_position, 1.8)
	await _bot.tap(&"special")
	return _vehicle(object_name)


func test_drive_and_leave() -> void:
	_define(&"t_car", &"core.ground", {&"seats": 2, &"grants_tags": [&"dig"] as Array[StringName]})
	_data.add(&"core.vehicle", "car", Vector3(3, 0.2, -3), {&"vehicle": &"t_car"})
	await _open()
	var car: BFVehicle = await _enter(&"car")
	var hero: BFCharacter = _bot.character()
	assert_eq(car.driver, hero)
	assert_eq(hero.mode, BFCharacter.Mode.SEATED)
	assert_true(hero.has_tag(&"dig"), "Riders have the abilities of the vehicle.")
	assert_eq(car.riders.size(), 2, "The partner rides along.")
	assert_true(BF.api.camera.mode is BFCameraChase)
	var from: Vector3 = car.body.global_position
	_bot.hold(&"move_up", true)
	await _bot.frames(120)
	_bot.hold(&"move_up", false)
	assert_gt(car.body.global_position.distance_to(from), 12.0)
	assert_lt(hero.global_position.distance_to(car.body.global_position), 2.0)
	await _bot.frames(90)
	await _bot.tap(&"special")
	assert_null(car.driver)
	assert_eq(car.riders.size(), 0)
	assert_eq(hero.mode, BFCharacter.Mode.NORMAL)
	assert_true(hero.hurtbox.is_active)
	await _bot.frames(20)
	assert_true(hero.is_on_floor())
	assert_false(BF.api.camera.mode is BFCameraChase)


func test_plane_flies_and_lands() -> void:
	_define(&"t_plane", &"core.air", {&"ceiling": 12.0})
	_data.add(&"core.vehicle", "plane", Vector3(3, 0.2, -3), {&"vehicle": &"t_plane"})
	await _open()
	var plane: BFVehicle = await _enter(&"plane")
	await _bot.frames(20)
	_bot.hold(&"jump", true)
	assert_true(await _bot.wait_for(func() -> bool: return plane.body.global_position.y > 8.0, 5.0))
	await _bot.frames(120)
	assert_lt(plane.body.global_position.y, 14.0, "The ceiling stops it.")
	_bot.hold(&"jump", false)
	await _bot.tap(&"special")
	assert_not_null(plane.driver, "Nobody gets out in the air.")
	_bot.hold(&"special", true)
	assert_true(await _bot.wait_for(func() -> bool: return plane.body.is_on_floor(), 6.0))
	_bot.hold(&"special", false)
	await _bot.frames(4)
	await _bot.tap(&"special")
	assert_null(plane.driver)


func test_boat_floats() -> void:
	_define(&"t_boat", &"core.water")
	_data.objects[0].properties[&"size"] = Vector3(12, 0.48, 12)
	_data.add(&"core.water", "lake", Vector3(0, -0.1, -36), {&"size": Vector3(60, 3, 60)})
	_data.add(&"core.vehicle", "boat", Vector3(0, 0.0, -7.6), {&"vehicle": &"t_boat"}, 180.0)
	await _open()
	var boat: BFVehicle = _vehicle(&"boat")
	await _bot.frames(60)
	assert_almost_eq(boat.body.global_position.y, -0.3, 0.25)
	boat.board(_bot.character())
	_bot.steer(Vector3.FORWARD)
	await _bot.frames(150)
	_bot.steer(Vector3.ZERO)
	assert_lt(boat.body.global_position.z, -15.0)
	assert_almost_eq(boat.body.global_position.y, -0.3, 0.3)


func test_weapon_choice_and_ram() -> void:
	var laser: BFVehicleWeapon = BFVehicleWeapon.new()
	var missile: BFVehicleWeapon = BFVehicleWeapon.new()
	missile.tags = [&"explosive"]
	missile.is_homing = true
	missile.blast_radius = 2.0
	_define(&"t_tank", &"core.ground", {&"weapons": [laser, missile] as Array[BFVehicleWeapon]})
	_data.add(&"core.vehicle", "tank", Vector3(0, 0.2, -2), {&"vehicle": &"t_tank"}, 180.0)
	_data.add(&"core.destructible", "silver", Vector3(0, 0, -16), {&"kind": "silver", &"size": Vector3(1.6, 1.92, 0.8)})
	_data.add(&"core.destructible", "crate", Vector3(0, 0, -30), {&"size": Vector3(8, 0.96, 0.8)})
	await _open([&"t_driver"])
	_vehicle(&"tank").board(_bot.character())
	_bot.hold(&"attack", true)
	assert_true(await _bot.wait_for(func() -> bool: return _level.find_object(&"silver") == null, 5.0), "Missiles break silver.")
	_bot.hold(&"attack", false)
	_vehicle(&"tank").def.weapons.clear()
	_bot.hold(&"move_up", true)
	assert_true(await _bot.wait_for(func() -> bool: return _level.find_object(&"crate") == null, 6.0), "Ramming breaks crates.")
	_bot.hold(&"move_up", false)


func test_wreck_returns() -> void:
	_define(&"t_car", &"core.ground", {&"max_hearts": 1})
	_data.vehicle = &"t_car"
	await _open()
	var car: BFVehicle = _bot.character().riding as BFVehicle
	assert_not_null(car, "The section starts in the vehicle.")
	await _bot.tap(&"special")
	assert_not_null(car.driver, "This section is played in the vehicle.")
	car.take_hit(BFHit.make(null, 5))
	assert_true(car.is_wrecked)
	assert_true(await _bot.wait_for(func() -> bool: return not car.is_wrecked, 4.0))
	assert_eq(car.health, 2)
	assert_eq(car.driver, _bot.character())


func test_second_player_gets_a_vehicle() -> void:
	_define(&"t_car", &"core.ground")
	_data.vehicle = &"t_car"
	await _open()
	var second: BFPlayer = BF.api.players.join(3)
	await _bot.frames(5)
	var friend: BFCharacter = second.active_character as BFCharacter
	assert_not_null(friend.riding)
	assert_ne(friend.riding, _bot.character().riding)
	assert_eq((friend.riding as BFVehicle).driver, friend)


func test_rail_and_transform() -> void:
	_define(&"t_robot", &"core.walker")
	_define(&"t_ship", &"core.space", {&"alternate": &"t_robot"})
	_data.vehicle = &"t_ship"
	_data.add(&"core.vehicle_rail", "rail", Vector3(0, 6, -4), {&"path": PackedVector3Array([Vector3.ZERO, Vector3(0, 0, -30), Vector3(20, 4, -50)]), &"speed": 20.0, &"catch_radius": 12.0})
	await _open()
	var ship: BFVehicle = _bot.character().riding as BFVehicle
	assert_true(await _bot.wait_for(func() -> bool: return ship.rail != null, 2.0))
	_bot.hold(&"move_right", true)
	await _bot.frames(60)
	assert_gt(ship.body.global_position.x, 3.0, "Players steer inside the window.")
	_bot.hold(&"move_right", false)
	var rail: BFVehicleRail = ship.rail
	watch_signals(rail)
	assert_true(await _bot.wait_for(func() -> bool: return ship.rail == null, 8.0))
	assert_signal_emitted(rail, "triggered")
	assert_gt(ship.body.global_position.x, 10.0)
	await _bot.tap(&"swap")
	assert_eq(ship.def.id, &"t_robot")


func test_summon_pad() -> void:
	_define(&"t_car", &"core.ground")
	var locked: BFVehicleDef = _define(&"t_bike", &"core.mount")
	locked.unlock = BFUnlockRule.new()
	locked.unlock.kind = BFUnlockRule.Kind.BUY
	_data.add(&"core.summon_pad", "pad", Vector3(2, 0, -2))
	await _open()
	var pad: BFSummonPad = _level.find_object(&"pad") as BFSummonPad
	assert_true(&"t_car" in pad.get_choices())
	assert_false(&"t_bike" in pad.get_choices())
	(BF.service(&"progress") as BFProgress).unlock(&"vehicles", &"t_bike")
	assert_true(&"t_bike" in pad.get_choices())
	await _bot.walk_to(pad.global_position, 0.8)
	await _bot.tap(&"special")
	assert_not_null(_level.find_object(&"pad_vehicle"))


func test_leave_button() -> void:
	_define(&"t_plane", &"core.air", {&"ceiling": 12.0})
	_data.add(&"core.vehicle", "plane", Vector3(3, 0.2, -3), {&"vehicle": &"t_plane"})
	await _open()
	assert_false(BFBinding.check("player.can_leave_vehicle"))
	var plane: BFVehicle = await _enter(&"plane")
	await _bot.frames(30)
	assert_true(BFBinding.check("player.can_leave_vehicle"))
	assert_eq(BFBinding.read("player.leave_vehicle_text"), "Get out")
	_bot.hold(&"jump", true)
	assert_true(await _bot.wait_for(func() -> bool: return plane.body.global_position.y > 8.0, 5.0))
	_bot.hold(&"jump", false)
	assert_eq(BFBinding.read("player.leave_vehicle_text"), "Land to get out")
	await _bot.tap(&"leave_vehicle")
	assert_not_null(plane.driver, "Nobody jumps out in the air.")
	_bot.hold(&"special", true)
	assert_true(await _bot.wait_for(func() -> bool: return plane.body.is_on_floor(), 6.0))
	_bot.hold(&"special", false)
	await _bot.frames(4)
	await _bot.tap(&"leave_vehicle")
	assert_null(plane.driver)
	assert_eq(_bot.character().mode, BFCharacter.Mode.NORMAL)


func test_leave_prompt_is_on_old_layouts_too() -> void:
	var hud: BFHud = BFHud.new()
	add_child_autofree(hud)
	var old: BFHudLayout = BFHudLayout.new()
	old.context = &"vehicle"
	for layout: BFHudLayout in [old, BFDefaultLayouts.make_hud(&"vehicle"), BFDefaultLayouts.make_hud(&"boss")] as Array[BFHudLayout]:
		var area: Control = hud._make_area(layout, 0)
		assert_eq(area.get_children().filter(func(child: Node) -> bool: return child is BFPromptWidget and (child as BFPromptWidget).action == &"leave_vehicle").size(), 1)


func test_leave_button_avoids_keys_of_the_game() -> void:
	assert_eq(BFInputBindings.get_key(&"leave_vehicle"), KEY_E)
	var before: Dictionary[StringName, int] = BFInputBindings.project_keys
	BFInputBindings.project_keys = {&"attack": KEY_E, &"special": KEY_F}
	assert_eq(BFInputBindings.get_key(&"leave_vehicle"), KEY_X)
	BFInputBindings.project_keys = before
