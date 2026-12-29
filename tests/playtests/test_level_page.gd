extends GutTest
## The Level Editor and the Logic page change levels, undo works, and the result can be played.

var _page: BFLevelPage
var _bot: BFBot
var _level: BFLevel


func before_each() -> void:
	BF.api = (BFKernel as BFKernelService).api
	BF.api.save.new_game(0)
	BF.api.players.join(BFPlayer.KEYBOARD)
	BFTestLevel.character(&"t_hero")
	_bot = BFBot.new(get_tree())
	_page = BFLevelPage.new()
	add_child_autofree(_page)
	var definition: BFLevelDef = BFLevelDef.new()
	definition.id = &"memory"
	definition.story_cast = [&"t_hero"] as Array[StringName]
	definition.sections = ["memory"]
	_page._show(definition, BFLevelPage.make_starter_section(), 0)


func after_each() -> void:
	if is_instance_valid(_level):
		_level.free()
	BFTestLevel.forget([&"t_hero"] as Array[StringName])
	await _bot.stop()
	BF.api.save.current_slot = -1


func _place(type: StringName, name: String, at: Vector3, values: Dictionary = {}) -> BFObjectData:
	var object: BFObjectData = BFObjectData.make(type, _page.level.make_name(name), at, values)
	_page.objects.add([object] as Array[BFObjectData])
	return object


func test_place_undo_redo() -> void:
	var count: int = _page.level.objects.size()
	_place(&"core.lever", "lever", Vector3(2, 0, 0))
	assert_eq(_page.level.objects.size(), count + 1)
	_page.history.undo()
	assert_eq(_page.level.objects.size(), count)
	_page.history.redo()
	assert_not_null(_page.level.find("lever"))


func test_rename_keeps_links() -> void:
	var door: BFObjectData = _place(&"core.door", "door", Vector3(0, 0, -4))
	var lever: BFObjectData = _place(&"core.lever", "lever", Vector3(2, 0, 0), {&"opens": [&"door"] as Array[StringName]})
	_page.level.logic.add(&"core.object_action", {&"object": &"door"})
	_page.objects.rename(door, "Big Gate")
	assert_eq(door.name, "big_gate")
	assert_eq(lever.properties[&"opens"], [&"big_gate"] as Array[StringName])
	assert_eq(_page.level.logic.nodes[0].properties[&"object"], &"big_gate")
	_page.history.undo()
	assert_eq(lever.properties[&"opens"], [&"door"] as Array[StringName])


func test_copies_keep_their_own_links() -> void:
	var door: BFObjectData = _place(&"core.door", "door", Vector3(0, 0, -4))
	var lever: BFObjectData = _place(&"core.lever", "lever", Vector3(2, 0, 0), {&"opens": [&"door"] as Array[StringName]})
	_page.objects.select([door, lever] as Array[BFObjectData])
	_page.objects.duplicate_selection()
	assert_eq(_page.level.find("lever_2").properties[&"opens"], [&"door_2"] as Array[StringName])


func test_terrain_brush() -> void:
	_page.terrain.create_terrain(8, 8)
	var tool: BFTerrainTool = _page.terrain
	tool._object = tool.find_terrain()
	tool._heights = (tool._object.properties[&"heights"] as PackedInt32Array).duplicate()
	tool.radius = 1
	tool.apply_brush(Vector2i(4, 4))
	assert_eq(tool._heights[4 * 8 + 4], 1)
	assert_eq(tool._heights[4 * 8 + 5], 1)
	assert_eq(tool._heights[0], 0)


func test_counters_and_heat_map() -> void:
	_place(&"core.collectible", "kit", Vector3(2, 0, 0), {&"type_id": &"core.minikit"})
	_place(&"core.stud_trail", "studs", Vector3(1, 0, 1), {&"kind": "gold", &"count": 4})
	assert_eq(_page.count_collectibles()[&"core.minikit"], 1)
	assert_eq(_page.get_stud_cells()[Vector2i(0, 0)], 400)
	_page.show_heat_map(true)
	_page.show_heat_map(false)


func test_logic_page() -> void:
	var logic: BFLogicPage = BFLogicPage.new()
	logic.level = _page.level
	add_child_autofree(logic)
	logic.open_level(_page.level, "Memory")
	var event: int = logic.add_node(&"core.object_event")
	var action: int = logic.add_node(&"core.object_action", Vector2(300, 0))
	logic.connect_ports(event, 0, action, 0)
	logic.set_property(event, &"object", &"lever")
	assert_eq(logic.graph.links, [Vector4i(event, 0, action, 0)] as Array[Vector4i])
	assert_eq(logic.edit.get_connection_list().size(), 1)
	logic.select([event, action] as Array[int])
	logic.copy()
	logic.paste()
	assert_eq(logic.graph.nodes.size(), 4)
	assert_eq(logic.graph.links.size(), 2)
	logic.history.undo()
	assert_eq(logic.graph.nodes.size(), 2)
	logic.select([event] as Array[int])
	logic.delete_selection()
	assert_eq(logic.graph.links.size(), 0)
	logic.history.undo()
	assert_eq(logic.graph.links.size(), 1)


## Builds a small level with the editor tools and plays it with the options of a play-test.
func test_build_check_and_play() -> void:
	_place(&"core.block", "wall", Vector3(0, 0, 0), {&"size": Vector3(24, 6.4, 0.4), &"move_offset": Vector3(0, -6.5, 0)})
	assert_false(_page.check().can_finish)
	_place(&"core.lever", "lever", Vector3(0, 0, 5), {&"opens": [&"wall"] as Array[StringName]})
	assert_true(_page.check().can_finish)
	_page.view.pivot = Vector3(0, 0, 6)
	_page.view.update_camera()
	var options: Dictionary = _page.get_play_options(false)
	options["start"] = [0.0, 0.1, 6.5]
	assert_eq(BFPlaytest.prepare(_page.level, options), OK)
	var stored: BFLevelData = ResourceLoader.load(BFPlaytest.SECTION, "", ResourceLoader.CACHE_MODE_IGNORE) as BFLevelData
	assert_eq(stored.objects.size(), _page.level.objects.size())
	_level = BFLevel.new()
	_level.def = _page.definition
	BF.api.flow.context = {&"level": &"memory", &"playtest": {&"data": stored, &"section": 0, &"start": Vector3(0, 0.1, 6.5), &"god": true, &"overlay": true}}
	get_tree().root.add_child(_level)
	await wait_physics_frames(5)
	var hero: BFCharacter = _level.party[0]
	assert_almost_eq(hero.global_position.z, 6.5, 1.0)
	var hearts: int = hero.health
	hero.take_hit(BFHit.make(null, 1))
	assert_eq(hero.health, hearts, "no damage in god mode")
	BF.api.flow.context = {}
