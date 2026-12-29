extends GutTest
## The Solvability Checker finds what players can and cannot reach.

const CAST: Array[StringName] = [&"t_a", &"t_b"]

var _data: BFLevelData
var _def: BFLevelDef
## The example game must not decide what is reachable here.
var _others: Dictionary[StringName, Resource] = {}


func before_each() -> void:
	BF.api = (BFKernel as BFKernelService).api
	BFTestLevel.add_slice()
	for id: StringName in BF.api.content.get_ids(&"characters"):
		_others[id] = BF.api.content.get_item(&"characters", id)
		BF.api.content.remove(&"characters", id)
	BFTestLevel.character(&"t_a")
	BFTestLevel.character(&"t_b")
	_data = BFLevelData.new()
	_data.add(&"core.block", "ground", Vector3(0, -0.48, 0), {&"size": Vector3(16, 0.48, 16)})
	_data.add(&"core.start", "start", Vector3(0, 0, 6))
	_data.add(&"core.level_end", "end", Vector3(0, 0, -6))
	_def = BFLevelDef.new()
	_def.story_cast = CAST


func after_each() -> void:
	BFTestLevel.remove_slice()
	BFTestLevel.forget([&"t_a", &"t_b", &"t_c"] as Array[StringName])
	for id: StringName in _others:
		BF.api.content.add(&"characters", _others[id])
	_others.clear()


func _check() -> BFSolver.Report:
	return BFSolver.new(_data, get_tree().root).check(_def)


func _wall(name: String, values: Dictionary = {}) -> void:
	var all: Dictionary = {&"size": Vector3(16, 6.24, 0.4)}
	all.merge(values)
	_data.add(&"core.block", name, Vector3(0, 0, 0), all)


func test_open_level() -> void:
	_data.add(&"core.collectible", "kit", Vector3(3, 0, 0))
	var report: BFSolver.Report = _check()
	assert_true(report.can_finish)
	assert_eq(report.story, ["kit"] as Array[String])
	assert_eq(report.unreachable.size(), 0)


func test_a_wall_blocks_and_a_lever_opens() -> void:
	_wall("wall")
	assert_false(_check().can_finish)
	_data.objects.pop_back()
	_wall("wall", {&"move_offset": Vector3(0, -6.3, 0)})
	assert_false(_check().can_finish)
	_data.add(&"core.lever", "lever", Vector3(3, 0, 3), {&"opens": [&"wall"] as Array[StringName]})
	assert_true(_check().can_finish)


func test_missing_ability_is_named() -> void:
	_data.add(&"core.block", "tower", Vector3(5, 0, 0), {&"size": Vector3(3.2, 7.2, 3.2)})
	_data.add(&"core.grapple_point", "hook", Vector3(5, 8.4, 1.6), {&"landing": Vector3(0, -1.1, -1.2), &"required": BFTagRequirement.all([&"t_special"])})
	_data.add(&"core.collectible", "kit", Vector3(5, 7.2, 0))
	var report: BFSolver.Report = _check()
	assert_true(report.can_finish)
	assert_eq(report.needs["kit"], PackedStringArray(["t_special"]))
	assert_eq(report.unreachable, ["kit"] as Array[String], "nobody can do it yet")
	BFTestLevel.character(&"t_c", [&"t_special"])
	report = _check()
	assert_eq(report.unreachable.size(), 0, "now there is somebody")
	assert_eq(report.story.size(), 0, "but not in the story")


func test_deliberately_unreachable() -> void:
	_data.add(&"core.collectible", "kit", Vector3(60, 0, 0))
	var report: BFSolver.Report = _check()
	assert_eq(report.unreachable, ["kit"] as Array[String])
	assert_false(report.needs.has("kit"))


func test_gaps() -> void:
	_data.objects[0].properties[&"size"] = Vector3(16, 0.48, 4)
	_data.objects[0].transform.origin = Vector3(0, -0.48, 6)
	_data.add(&"core.block", "far", Vector3(0, -0.48, -1), {&"size": Vector3(16, 0.48, 4)})
	_data.find("end").transform.origin = Vector3(0, 0, -1)
	assert_true(_check().can_finish, "3 m can be jumped")
	_data.find("far").transform.origin.z = -8
	_data.find("end").transform.origin.z = -8
	assert_false(_check().can_finish, "10 m cannot")


func test_logic_graph_is_understood() -> void:
	_wall("wall", {&"move_offset": Vector3(0, -6.3, 0)})
	_data.add(&"core.pressure_pad", "pad_a", Vector3(3, 0, 5))
	_data.add(&"core.build_pile", "pile", Vector3(-3, 0, 5))
	var graph: BFLogicGraph = _data.logic
	var all: int = graph.add(&"core.all", {&"needed": 2})
	graph.connect_nodes(graph.add(&"core.object_event", {&"object": &"pad_a"}), all, 0, 0)
	assert_false(_check().can_finish)
	graph.connect_nodes(graph.add(&"core.object_event", {&"object": &"pile", &"event": &"built"}), all, 0, 1)
	graph.connect_nodes(all, graph.add(&"core.object_action", {&"object": &"wall", &"action": &"open"}))
	assert_true(_check().can_finish)


func test_studs_and_warnings() -> void:
	_data.add(&"core.stud_trail", "studs", Vector3(2, 0, 2), {&"kind": "gold", &"count": 5})
	_data.add(&"core.destructible", "crate", Vector3(-2, 0, 2), {&"studs": 300})
	_data.add(&"core.destructible", "vault", Vector3(-4, 0, 2), {&"studs": 1000, &"kind": "silver"})
	_data.add(&"core.lever", "lever", Vector3(4, 0, 2), {&"opens": [&"nothing"] as Array[StringName]})
	var report: BFSolver.Report = _check()
	assert_eq(report.studs_story, 800)
	assert_string_contains("\n".join(PackedStringArray(report.warnings)), "'nothing'")


func test_shipped_level_is_solvable() -> void:
	var definition: BFLevelDef = BF.api.content.get_item(&"levels", &"slice") as BFLevelDef
	var started: int = Time.get_ticks_msec()
	var report: BFSolver.Report = BFSolver.new(definition.load_section(0), get_tree().root).check(definition)
	gut.p("Checked in %d ms" % (Time.get_ticks_msec() - started))
	assert_true(report.can_finish, str(report.unused))
	assert_eq(report.unreachable.size(), 0)
