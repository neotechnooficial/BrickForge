extends GutTest
## Builds a car in the Vehicle Editor and drives it.

var _bot: BFBot
var _page: BFVehiclePage


func before_each() -> void:
	BF.api = (BFKernel as BFKernelService).api
	BF.api.save.new_game(0)
	BF.api.players.join(BFPlayer.KEYBOARD)
	_bot = BFBot.new(get_tree())
	_page = BFVehiclePage.new()
	add_child_autofree(_page)
	_page.folder = "user://test_vehicles"


func after_each() -> void:
	BF.api.content.remove(&"vehicles", &"t_buggy")
	BF.api.content.remove(&"levels", &"test_course")
	for file: String in DirAccess.get_files_at("user://test_vehicles"):
		DirAccess.remove_absolute("user://test_vehicles/" + file)
	await _bot.stop()
	BF.api.save.directory = "user://saves"
	BF.api.save.current_slot = -1


func _add(part: String, at: Vector3, turn: float = 0.0) -> void:
	_page.workshop.tool.add_brick(part, 4, Transform3D(Basis(Vector3.UP, turn), at))
	_page.workshop.tool.select(PackedInt32Array([_page.get_def().model.bricks.size() - 1]))


func test_build_and_drive() -> void:
	_page.create("T Buggy")
	var def: BFVehicleDef = _page.get_def()
	assert_gt(def.get_problems().size(), 0)
	for side: float in [-0.8, 0.8]:
		for ahead: float in [-0.8, 0.8]:
			_add("3941", Vector3(side, 0.6, ahead))
			_page.make_wheel()
	_add("3001", Vector3(0, 0.9, 0), PI * 0.5)
	_page.add_seat()
	_page.add_muzzle()
	_page.use_type(0)
	var choices: Array = _page.get_weapon_choices()
	_page.change(def, &"weapons", [(choices[1][1] as Callable).call() as BFVehicleWeapon] as Array[BFVehicleWeapon])
	assert_eq(def.weapons[0].muzzles, [&"muzzle_1"] as Array[StringName])
	assert_eq(def.get_problems(), PackedStringArray())
	assert_true(_page.save())
	var stored: BFVehicleDef = ResourceLoader.load("user://test_vehicles/t_buggy.tres", "", ResourceLoader.CACHE_MODE_IGNORE) as BFVehicleDef
	assert_eq(stored.model.groups.size(), 4)
	assert_eq(BFPlaytest.run_course(stored, "vehicle"), OK)
	assert_true(await _bot.wait_for(func() -> bool: return _bot.character() != null and _bot.character().riding != null, 10.0))
	var car: BFVehicle = _bot.character().riding as BFVehicle
	_bot.hold(&"move_down", true)
	await _bot.frames(60)
	_bot.hold(&"move_down", false)
	assert_gt(car.body.global_position.distance_to(car.home.origin), 1.5)


func test_undo_type() -> void:
	_page.create("T Buggy")
	var speed: float = _page.get_def().max_speed
	_page.use_type(3)
	assert_eq(_page.get_def().type, &"core.air")
	_page.history.undo()
	assert_eq(_page.get_def().type, &"core.ground")
	assert_eq(_page.get_def().max_speed, speed)
