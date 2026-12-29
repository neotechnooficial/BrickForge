extends GutTest
## Logic graphs in a running level. The first test is the M4 example: two pads and a build pile open a door.

var _bot: BFBot
var _level: BFLevel
var _data: BFLevelData
var _graph: BFLogicGraph


func before_each() -> void:
	BF.api = (BFKernel as BFKernelService).api
	BF.api.save.new_game(0)
	BF.api.players.join(BFPlayer.KEYBOARD)
	_bot = BFBot.new(get_tree())
	_data = BFTestLevel.data()
	_data.add(&"core.block", "gate", Vector3(15, 0, 0), {&"move_offset": Vector3(0, -3, 0)})
	_graph = _data.logic


func after_each() -> void:
	if is_instance_valid(_level):
		_level.free()
	BFTestLevel.forget([&"t_hero", &"t_pal"] as Array[StringName])
	await _bot.stop()
	BF.api.save.current_slot = -1


func _open() -> void:
	BFTestLevel.character(&"t_hero")
	BFTestLevel.character(&"t_pal")
	_level = BFTestLevel.open(get_tree(), _data, [&"t_hero", &"t_pal"] as Array[StringName])
	await _bot.frames(10)


func _gate_is_open() -> bool:
	return (_level.find_object(&"gate") as BFBlock).is_open


func test_two_pads_and_a_build_pile() -> void:
	_data.add(&"core.pressure_pad", "pad_a", Vector3(4, 0, 0))
	_data.add(&"core.pressure_pad", "pad_b", Vector3(-4, 0, 0))
	_data.add(&"core.build_pile", "pile", Vector3(0, 0, -4), {&"build_seconds": 0.5})
	var all: int = _graph.add(&"core.all", {&"needed": 3})
	for index: int in 3:
		_graph.connect_nodes(_graph.add(&"core.object_event", {&"object": [&"pad_a", &"pad_b", &"pile"][index], &"event": [&"activated", &"activated", &"built"][index]}), all, 0, index)
	var open: int = _graph.add(&"core.object_action", {&"object": &"gate", &"action": &"open"})
	var look: int = _graph.add(&"core.show_place", {&"object": &"gate", &"seconds": 0.5})
	var talk: int = _graph.add(&"core.message", {&"text": "The door is open!"})
	_graph.connect_nodes(all, open)
	_graph.connect_nodes(open, look)
	_graph.connect_nodes(look, talk)
	await _open()
	await _bot.walk_to(Vector3(4, 0, 0))
	await _bot.walk_to(Vector3(-4, 0, 0))
	assert_false(_gate_is_open())
	await _bot.use(&"pile", _gate_is_open, 4.0)
	assert_true(_gate_is_open())
	assert_true(await _bot.wait_for(func() -> bool: return BFHud.message == "The door is open!", 3.0), "the camera comes back, then the text appears")


func test_variables_loop_and_conditions() -> void:
	var start: int = _graph.add(&"core.level_start")
	var loop: int = _graph.add(&"core.loop", {&"times": 3, &"pause_seconds": 0.05})
	var count: int = _graph.add(&"core.set_variable", {&"variable": &"n"})
	var check: int = _graph.add(&"core.compare", {&"variable": &"n", &"operator": "≥", &"value": "3"})
	var open: int = _graph.add(&"core.object_action", {&"object": &"gate"})
	_graph.connect_nodes(start, loop)
	_graph.connect_nodes(loop, count)
	_graph.connect_nodes(loop, check, 1)
	_graph.connect_nodes(check, open)
	await _open()
	await _bot.frames(30)
	assert_eq(_level.session.variables[&"n"], 3.0)
	assert_true(_gate_is_open())
	assert_has(Array(_level.logic.history), open)


func test_saved_variables_survive() -> void:
	BF.api.logic.set_variable("save", &"met_king", 1.0)
	BF.api.logic.set_variable("global", &"music", "x")
	assert_eq(BF.api.logic.get_variable("save", &"met_king"), 1.0)
	assert_eq((BF.service(&"progress") as BFProgress).data()["variables"]["met_king"], 1.0)
	assert_eq(BF.api.logic.get_variable("global", &"music"), "x")
	assert_eq(BF.api.logic.get_variable("level", &"unknown"), 0)


func test_circles_do_not_freeze_the_game() -> void:
	var start: int = _graph.add(&"core.level_start")
	var a: int = _graph.add(&"core.sequence")
	var b: int = _graph.add(&"core.sequence")
	_graph.connect_nodes(start, a)
	_graph.connect_nodes(a, b)
	_graph.connect_nodes(b, a)
	await _open()
	assert_push_error("runs in circles")


func test_every_node_can_be_created() -> void:
	for id: StringName in BF.api.registry.get_ids(&"logic_nodes"):
		var data: BFLogicNodeData = BFLogicNodeData.new()
		data.type = id
		var node: BFLogicNode = BF.api.logic.create(data)
		assert_not_null(node, String(id))
		assert_typeof(node.describe(), TYPE_STRING)
		assert_true(node.get_inputs().size() + node.get_outputs().size() > 0)
