extends GutTest
## M4 acceptance: build a traffic light in the Prop Creator, blow it up in a level, reuse it through .bfprop.

const PACKAGE: String = "user://traffic_light.bfprop"
const FOLDER: String = "user://test_props"

var _page: BFPropPage
var _bot: BFBot
var _level: BFLevel


func before_each() -> void:
	BF.api = (BFKernel as BFKernelService).api
	BF.api.save.new_game(0)
	BF.api.players.join(BFPlayer.KEYBOARD)
	_bot = BFBot.new(get_tree())
	_page = BFPropPage.new()
	add_child_autofree(_page)


func after_each() -> void:
	if is_instance_valid(_level):
		_level.free()
	BFTestLevel.forget([&"t_hero"] as Array[StringName])
	for file: String in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER.path_join(file))
	DirAccess.remove_absolute(PACKAGE)
	await _bot.stop()
	BF.api.save.current_slot = -1


func _add(part: String, color: int, height: float, forward: float = 0.0) -> void:
	_page.tool.add_brick(part, color, Transform3D(Basis.IDENTITY, Vector3(0.0, height, forward)))


func _build() -> void:
	# Pole
	for index: int in 5:
		_add("3005", 0, BF.BRICK * (index + 1))
	# Housing with three lamps
	for index: int in 3:
		_add("3004", 0, BF.BRICK * (index + 6), 0.0)
	var colors: Array[int] = [2, 14, 4]
	for index: int in 3:
		_add("3005", colors[index], BF.BRICK * (index + 6), 0.4)
		_page.tool.select(PackedInt32Array([_page.prop.bricks.size() - 1]))
		_page.add_group(["green", "yellow", "red"][index] as String)
		_page.add_light()


func test_traffic_light() -> void:
	_build()
	var prop: BFPropData = _page.prop
	assert_eq(prop.groups.size(), 3)
	assert_eq(prop.lights.size(), 3)
	assert_eq(prop.lights[2].glow_group, &"red")
	var parts: Array[Vector2] = [Vector2(0.0, 0.5), Vector2(0.5, 0.6), Vector2(0.6, 1.0)]
	for index: int in 3:
		prop.lights[index].pattern = "cycle"
		prop.lights[index].seconds = 2.0
		prop.lights[index].on_from = parts[index].x
		prop.lights[index].on_to = parts[index].y
	# What it does in the game
	_page.history.set_value("Purpose", prop, &"object_type", &"core.destructible")
	_page.set_property(&"kind", "silver")
	_page.set_property(&"studs", 500)
	# Undo and redo keep it intact
	for index: int in 3:
		_page.history.undo()
	assert_eq(prop.object_type, &"core.prop")
	for index: int in 3:
		_page.history.redo()
	assert_eq(prop.properties[&"studs"], 500)
	# Export, then import like another project would
	prop.id = &"traffic_light"
	prop.display_name = "Traffic Light"
	assert_eq(BFPropPackage.export_prop(prop, PACKAGE), OK)
	var package: BFPropPackage = BFPropPackage.open(PACKAGE)
	assert_eq(package.error, "")
	var path: String = package.install(FOLDER)
	assert_true(ResourceLoader.exists(path), path)
	await _use_in_level(path)


func _use_in_level(path: String) -> void:
	var data: BFLevelData = BFTestLevel.data()
	data.objects.append(BFLevelPlacer.make_prop_object(load(path) as BFPropData, data, Vector3(0, 0, -5)))
	var bomb: BFProjectileAbility = BFProjectileAbility.new()
	bomb.grants_tags = [&"explosive"]
	BFTestLevel.character(&"t_hero", [], [bomb] as Array[BFAbility])
	_level = BFTestLevel.open(get_tree(), data, [&"t_hero"] as Array[StringName])
	await _bot.frames(10)
	var light: BFDestructible = _level.find_object(&"traffic_light") as BFDestructible
	assert_not_null(light)
	assert_eq(light.kind, "silver")
	var visual: BFPropVisual = light.find_children("*", "Node3D", true, false).filter(func(node: Node) -> bool: return node is BFPropVisual)[0]
	var seen: Dictionary[int, bool] = {}
	for step: int in 130:
		await _bot.frames(1)
		for lamp: int in 3:
			if (visual._lamps[lamp][1] as OmniLight3D).visible:
				seen[lamp] = true
	assert_eq(seen.size(), 3, "all three lamps light up in turn")
	light.take_hit(BFHit.make(_bot.character(), 5, [&"melee"] as Array[StringName]))
	assert_true(light.is_enabled, "fists do nothing")
	_bot.character().facing = Vector3.FORWARD
	await _bot.tap(&"special")
	assert_true(await _bot.wait_for(func() -> bool: return _level.find_object(&"traffic_light") == null, 3.0), "the bomb breaks it")
	var value: int = _level.session.studs
	for stud: BFStudField.Stud in BFStudField.current._studs:
		if stud.kind != BFStudField.HEART:
			value += (BF.service(&"economy") as BFEconomy).get_value(stud.kind)
	assert_eq(value, 500, "drops 500 studs")
