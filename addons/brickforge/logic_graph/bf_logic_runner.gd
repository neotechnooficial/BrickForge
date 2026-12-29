class_name BFLogicRunner
extends Node
## Runs a logic graph in a level. Sends its state to the editor while the game is tested.

const MAX_STEPS_PER_FRAME: int = 2000
## Nodes that call each other without a pause.
const MAX_DEPTH: int = 100

var graph: BFLogicGraph
var level: BFLevelBase
var nodes: Dictionary[int, BFLogicNode] = {}
## Node ids that stop the game when they are reached. Set by the editor.
static var breakpoints: Dictionary[int, bool] = {}
## Last nodes that ran, newest last. Used by tests and the debugger.
var history: PackedInt32Array = PackedInt32Array()

var _steps: int = 0
var _depth: int = 0
var _is_stopped: bool = false
var _subscriptions: Array[Array] = []


func _init(logic_graph: BFLogicGraph, for_level: BFLevelBase) -> void:
	graph = logic_graph
	level = for_level
	name = "Logic"
	for data: BFLogicNodeData in graph.nodes:
		var node: BFLogicNode = BF.api.logic.create(data)
		if node == null:
			BFLog.error(&"logic", "Unknown node '%s'. Is its module enabled?" % data.type)
			continue
		node.runner = self
		node.id = data.id
		nodes[data.id] = node


func _ready() -> void:
	set_physics_process(not nodes.is_empty())
	for node: BFLogicNode in nodes.values():
		node._start()


func _exit_tree() -> void:
	for node: BFLogicNode in nodes.values():
		node._stop()
	for entry: Array in _subscriptions:
		BF.api.events.unsubscribe(entry[0] as StringName, entry[1] as Callable)
	_subscriptions.clear()


func _physics_process(delta: float) -> void:
	_steps = 0
	_is_stopped = false
	for node: BFLogicNode in nodes.values():
		node._tick(delta)


func listen(event: StringName, action: Callable) -> void:
	BF.api.events.subscribe(event, action)
	_subscriptions.append([event, action])


func follow(from: int, output: int, data: Dictionary) -> void:
	for link: Vector4i in graph.get_targets(from, output):
		run(link.z, link.w, data)


func run(id: int, input: int, data: Dictionary) -> void:
	var node: BFLogicNode = nodes.get(id)
	if node == null:
		return
	_steps += 1
	if _is_stopped or _steps > MAX_STEPS_PER_FRAME or _depth > MAX_DEPTH:
		if not _is_stopped:
			_is_stopped = true
			BFLog.error(&"logic", "The logic graph runs in circles. Add a Wait node.")
		return
	_report(id)
	_depth += 1
	node._run(input, data)
	_depth -= 1


## Events call this before they continue, so they light up in the editor too.
func _report(id: int) -> void:
	history.append(id)
	if history.size() > 200:
		history = history.slice(100)
	if not EngineDebugger.is_active():
		return
	var variables: Dictionary = {}
	if BFSession.current != null:
		for key: StringName in BFSession.current.variables:
			variables[String(key)] = str(BFSession.current.variables[key])
	EngineDebugger.send_message("brickforge:node", [id, variables])
	if breakpoints.has(id):
		EngineDebugger.send_message("brickforge:break", [id])
		get_tree().paused = true


func start_from(id: int, output: int, data: Dictionary = {}) -> void:
	_report(id)
	follow(id, output, data)


## Messages from the editor: breakpoints and continue.
static func on_debugger_message(message: String, data: Array) -> bool:
	match message:
		"breakpoints":
			breakpoints.clear()
			for id: Variant in data:
				breakpoints[int(str(id))] = true
		"continue":
			(Engine.get_main_loop() as SceneTree).paused = false
		_:
			return false
	return true
