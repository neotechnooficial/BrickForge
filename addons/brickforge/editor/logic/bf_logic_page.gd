@tool
class_name BFLogicPage
extends VBoxContainer
## The Logic Graph editor: connects events, conditions and actions of a level section.

const CATEGORY_COLORS: Dictionary[String, Color] = {
	"Events": Color("2f8f4e"), "Conditions": Color("b8862b"), "Actions": Color("2f6fb8"), "Flow": Color("7a4fb0"),
}
const HIGHLIGHT_SECONDS: float = 0.8

var undo_redo: EditorUndoRedoManager
var history: BFEditHistory
var level: BFLevelData
var graph: BFLogicGraph
var edit: GraphEdit
var breakpoints: Dictionary[int, bool] = {}
var debugger: BFLogicDebugger

var _title: Label
var _inspector: VBoxContainer
var _variables: Label
var _continue: Button
var _suggest: BFSuggest = BFSuggest.new()
var _add_position: Vector2 = Vector2.ZERO
var _highlights: Dictionary[int, float] = {}
var _is_rebuilding: bool = false
var _move_before: Dictionary[int, Vector2] = {}

static var _clipboard: BFLogicGraph


func _ready() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	history = BFEditHistory.new(undo_redo)
	var bar: HFlowContainer = HFlowContainer.new()
	add_child(bar)
	_title = BFEditorUI.heading("Logic")
	_title.custom_minimum_size.x = 200.0 * BFEditorUI.scale()
	bar.add_child(_title)
	bar.add_child(BFEditorUI.button("Open level", _show_level_menu))
	bar.add_child(BFEditorUI.button("Save", save))
	bar.add_child(BFEditorUI.button("Add node ▾", func() -> void:
		_add_position = (edit.scroll_offset + edit.size * 0.4) / edit.zoom
		_show_add_menu(), "Or click the right mouse button in the graph"))
	bar.add_child(BFEditorUI.button("Breakpoint", toggle_breakpoint, "The game stops when the selected node runs (F9)"))
	_continue = BFEditorUI.button("Continue", func() -> void: debugger.send_continue(), "Goes on after a breakpoint")
	_continue.disabled = true
	bar.add_child(_continue)
	var split: HSplitContainer = HSplitContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(split)
	edit = GraphEdit.new()
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit.size_flags_stretch_ratio = 3.0
	edit.right_disconnects = true
	edit.show_arrange_button = true
	edit.connection_request.connect(_on_connect)
	edit.disconnection_request.connect(_on_disconnect)
	edit.delete_nodes_request.connect(func(_names: Array[StringName]) -> void: delete_selection())
	edit.popup_request.connect(func(at: Vector2) -> void:
		_add_position = (edit.scroll_offset + at) / edit.zoom
		_show_add_menu())
	edit.node_selected.connect(func(_node: Node) -> void: _refresh_inspector())
	edit.node_deselected.connect(func(_node: Node) -> void: _refresh_inspector())
	edit.begin_node_move.connect(func() -> void: _move_before = _get_positions())
	edit.end_node_move.connect(_on_moved)
	edit.copy_nodes_request.connect(copy)
	edit.paste_nodes_request.connect(paste)
	edit.duplicate_nodes_request.connect(func() -> void:
		copy()
		paste())
	split.add_child(edit)
	var side: VBoxContainer = VBoxContainer.new()
	side.custom_minimum_size.x = 300.0 * BFEditorUI.scale()
	split.add_child(side)
	_inspector = VBoxContainer.new()
	side.add_child(BFEditorUI.scroll(_inspector))
	side.add_child(BFEditorUI.heading("Variables while testing"))
	_variables = BFEditorUI.label("Start a play-test to see them.", true)
	side.add_child(_variables)
	if debugger != null:
		debugger.node_ran.connect(_on_node_ran)
		debugger.stopped.connect(_on_stopped)
		debugger.ended.connect(func() -> void: _continue.disabled = true)
	if level == null:
		var ids: Array[StringName] = BF.api.content.get_ids(&"levels")
		if not ids.is_empty():
			var def: BFLevelDef = BF.api.content.get_item(&"levels", ids[0]) as BFLevelDef
			open_level(def.load_section(0), def.display_name)
	else:
		rebuild()


func open_level(data: BFLevelData, title: String) -> void:
	level = data
	graph = data.logic
	history.context = data
	_suggest.level = data
	breakpoints.clear()
	_title.text = "Logic · %s" % title
	rebuild()


func _show_level_menu() -> void:
	var menu: PopupMenu = PopupMenu.new()
	var entries: Array[Array] = []
	for id: StringName in BF.api.content.get_ids(&"levels"):
		var def: BFLevelDef = BF.api.content.get_item(&"levels", id) as BFLevelDef
		for index: int in def.sections.size():
			menu.add_item("%s, section %s" % [def.display_name, char(65 + index)])
			entries.append([def, index])
	menu.index_pressed.connect(func(index: int) -> void:
		var def: BFLevelDef = entries[index][0]
		open_level(def.load_section(entries[index][1] as int), def.display_name))
	_popup(menu)


func _popup(menu: PopupMenu) -> void:
	BFEditorUI.add_dialog(self, menu)
	menu.position = Vector2i(get_screen_position() + get_local_mouse_position())
	menu.popup()


func save() -> void:
	if level != null and not level.resource_path.is_empty():
		BFEditorUI.save_resource(level, level.resource_path)


# --- Showing the graph -------------------------------------------------------------------------

func rebuild() -> void:
	if edit == null or graph == null:
		return
	_is_rebuilding = true
	var selected: Array[int] = get_selected_ids()
	edit.clear_connections()
	for child: Node in edit.get_children():
		if child is GraphNode:
			edit.remove_child(child)
			child.queue_free()
	for data: BFLogicNodeData in graph.nodes:
		var box: GraphNode = _make_box(data)
		edit.add_child(box)
		box.selected = data.id in selected
	for link: Vector4i in graph.links:
		if edit.has_node(NodePath(str(link.x))) and edit.has_node(NodePath(str(link.z))):
			edit.connect_node(str(link.x), link.y, str(link.z), link.w)
	_is_rebuilding = false
	_refresh_inspector()


func _make_box(data: BFLogicNodeData) -> GraphNode:
	var box: GraphNode = GraphNode.new()
	box.name = str(data.id)
	box.position_offset = data.position
	var type: BFLogicApi.NodeType = BF.api.logic.get_type(data.type)
	var node: BFLogicNode = BF.api.logic.create(data)
	if node == null:
		box.title = "Unknown: %s" % data.type
		box.add_child(BFEditorUI.label("Its module is switched off."))
		box.set_slot(0, true, 0, Color.WHITE, true, 0, Color.WHITE)
		return box
	box.title = ("● " if breakpoints.has(data.id) else "") + type.display_name
	var color: Color = CATEGORY_COLORS.get(type.category, Color("4c7a80"))
	for state: StringName in [&"titlebar", &"titlebar_selected"] as Array[StringName]:
		var style: StyleBoxFlat = StyleBoxFlat.new()
		style.bg_color = color.lightened(0.25) if state == &"titlebar_selected" else color
		style.set_content_margin_all(6.0)
		style.corner_radius_top_left = 5
		style.corner_radius_top_right = 5
		box.add_theme_stylebox_override(state, style)
	var inputs: PackedStringArray = node.get_inputs()
	var outputs: PackedStringArray = node.get_outputs()
	for index: int in maxi(maxi(inputs.size(), outputs.size()), 1):
		var left: Label = BFEditorUI.label(inputs[index] if index < inputs.size() else "")
		var right: Label = BFEditorUI.label(outputs[index] if index < outputs.size() else "")
		left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		right.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		box.add_child(BFEditorUI.row([left, right]))
		box.set_slot(index, index < inputs.size(), 0, Color.WHITE, index < outputs.size(), 0, Color.WHITE)
	var text: String = node.describe()
	if not text.is_empty():
		box.add_child(BFEditorUI.label(text, true))
	return box


func get_selected_ids() -> Array[int]:
	var result: Array[int] = []
	for child: Node in edit.get_children():
		if child is GraphNode and (child as GraphNode).selected:
			result.append(String(child.name).to_int())
	return result


func select(ids: Array[int]) -> void:
	for child: Node in edit.get_children():
		if child is GraphNode:
			(child as GraphNode).selected = String(child.name).to_int() in ids
	_refresh_inspector()


func _refresh_inspector() -> void:
	if _is_rebuilding or _inspector == null:
		return
	BFEditorUI.clear(_inspector)
	var ids: Array[int] = get_selected_ids()
	if ids.size() != 1:
		_inspector.add_child(BFEditorUI.label("Right-click the graph to add a node.\nDrag from an output to an input to connect.", true))
		return
	var data: BFLogicNodeData = graph.find(ids[0])
	var node: BFLogicNode = BF.api.logic.create(data) if data != null else null
	if node == null:
		return
	_inspector.add_child(BFEditorUI.heading(BF.api.logic.get_type(data.type).display_name))
	var summary: Label = BFEditorUI.label(BFObjectPalette.get_summary(node.get_script() as GDScript), true)
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_inspector.add_child(summary)
	var panel: BFPropertyPanel = BFPropertyPanel.new()
	panel.suggest = _get_options.bind(data)
	_inspector.add_child(panel)
	panel.show_object(node)
	panel.value_changed.connect(func(property: StringName, value: Variant) -> void: set_property.call_deferred(data.id, property, value))


## Suggestions depend on the object the node is about.
func _get_options(field: StringName, data: BFLogicNodeData) -> PackedStringArray:
	if field in [&"event", &"action"] and level != null:
		var object: BFObjectData = level.find(str(data.properties.get(&"object", "")))
		var type: BFObjectType = BF.api.objects.get_type(object.type) if object != null else null
		if type != null:
			var node: BFLevelObject = type.create()
			var names: Array[StringName] = node.get_logic_events() if field == &"event" else node.get_logic_actions()
			node.free()
			return PackedStringArray(names)
		if data.type == &"core.game_event":
			return PackedStringArray(BF.api.events.get_declared_ids())
	if field in [&"objective", &"objective_id"] and level != null:
		var ids: PackedStringArray = PackedStringArray()
		for objective: BFObjectiveData in level.objectives:
			ids.append(String(objective.id))
		return ids
	if field == &"minigame":
		return PackedStringArray(BF.api.registry.get_ids(&"minigames"))
	if field == &"music":
		return PackedStringArray(BFComposer.TUNES.keys())
	return _suggest.get_options(field)


# --- Changes -----------------------------------------------------------------------------------

func _commit(title: String, nodes: Array[BFLogicNodeData], links: Array[Vector4i], selected: Array[int]) -> void:
	history.commit(title, _apply.bind(nodes, links, selected), _apply.bind(graph.nodes.duplicate(), graph.links.duplicate(), get_selected_ids()))


func _apply(nodes: Array[BFLogicNodeData], links: Array[Vector4i], selected: Array[int]) -> void:
	graph.nodes = nodes
	graph.links = links
	rebuild()
	select(selected)


func add_node(type: StringName, at: Vector2 = Vector2.ZERO) -> int:
	var data: BFLogicNodeData = BFLogicNodeData.new()
	data.id = graph.get_next_id()
	data.type = type
	data.position = at.snapped(Vector2(20.0, 20.0))
	var nodes: Array[BFLogicNodeData] = graph.nodes.duplicate()
	nodes.append(data)
	_commit("Add node", nodes, graph.links.duplicate(), [data.id] as Array[int])
	return data.id


func delete_selection() -> void:
	var ids: Array[int] = get_selected_ids()
	if ids.is_empty():
		return
	_commit("Delete nodes", graph.nodes.filter(func(data: BFLogicNodeData) -> bool: return data.id not in ids),
		graph.links.filter(func(link: Vector4i) -> bool: return link.x not in ids and link.z not in ids), [] as Array[int])


func set_property(id: int, property: StringName, value: Variant) -> void:
	var data: BFLogicNodeData = graph.find(id)
	if data == null:
		return
	var values: Dictionary[StringName, Variant] = data.properties.duplicate()
	values[property] = value
	history.set_value("Change node", data, &"properties", values, rebuild)


func connect_ports(from: int, output: int, to: int, input: int) -> void:
	var link: Vector4i = Vector4i(from, output, to, input)
	if link in graph.links or from == to:
		return
	var links: Array[Vector4i] = graph.links.duplicate()
	links.append(link)
	_commit("Connect nodes", graph.nodes.duplicate(), links, get_selected_ids())


func _on_connect(from: StringName, output: int, to: StringName, input: int) -> void:
	connect_ports.call_deferred(String(from).to_int(), output, String(to).to_int(), input)


func _on_disconnect(from: StringName, output: int, to: StringName, input: int) -> void:
	var links: Array[Vector4i] = graph.links.duplicate()
	links.erase(Vector4i(String(from).to_int(), output, String(to).to_int(), input))
	_commit.call_deferred("Disconnect nodes", graph.nodes.duplicate(), links, get_selected_ids())


func _get_positions() -> Dictionary[int, Vector2]:
	var result: Dictionary[int, Vector2] = {}
	for child: Node in edit.get_children():
		if child is GraphNode:
			result[String(child.name).to_int()] = (child as GraphNode).position_offset
	return result


func _on_moved() -> void:
	var after: Dictionary[int, Vector2] = _get_positions()
	history.commit("Move nodes", _apply_positions.bind(after), _apply_positions.bind(_move_before.duplicate()))


func _apply_positions(positions: Dictionary[int, Vector2]) -> void:
	for id: int in positions:
		var data: BFLogicNodeData = graph.find(id)
		if data != null:
			data.position = positions[id]
			(edit.get_node(str(id)) as GraphNode).position_offset = positions[id]


func copy() -> void:
	var ids: Array[int] = get_selected_ids()
	_clipboard = BFLogicGraph.new()
	for id: int in ids:
		_clipboard.nodes.append(graph.find(id).duplicate(true) as BFLogicNodeData)
	_clipboard.links = graph.links.filter(func(link: Vector4i) -> bool: return link.x in ids and link.z in ids)


func paste() -> void:
	if _clipboard == null or _clipboard.nodes.is_empty():
		return
	var nodes: Array[BFLogicNodeData] = graph.nodes.duplicate()
	var links: Array[Vector4i] = graph.links.duplicate()
	var ids: Dictionary[int, int] = {}
	var next: int = graph.get_next_id()
	for source: BFLogicNodeData in _clipboard.nodes:
		var copied: BFLogicNodeData = source.duplicate(true)
		ids[source.id] = next
		copied.id = next
		copied.position += Vector2(40.0, 40.0)
		nodes.append(copied)
		next += 1
	for link: Vector4i in _clipboard.links:
		links.append(Vector4i(ids[link.x], link.y, ids[link.z], link.w))
	var selected: Array[int] = []
	selected.assign(ids.values())
	_commit("Paste nodes", nodes, links, selected)


func _show_add_menu() -> void:
	if graph == null:
		return
	var menu: PopupMenu = PopupMenu.new()
	var groups: Dictionary[String, PopupMenu] = {}
	for id: StringName in BF.api.registry.get_ids(&"logic_nodes"):
		var type: BFLogicApi.NodeType = BF.api.logic.get_type(id)
		if not groups.has(type.category):
			groups[type.category] = PopupMenu.new()
			menu.add_submenu_node_item(type.category, groups[type.category])
			groups[type.category].index_pressed.connect(func(index: int) -> void:
				add_node(groups[type.category].get_item_metadata(index) as StringName, _add_position))
		groups[type.category].add_item(type.display_name)
		groups[type.category].set_item_metadata(groups[type.category].item_count - 1, id)
	_popup(menu)


# --- Debugging ---------------------------------------------------------------------------------

func _shortcut_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event is InputEventKey and event.is_pressed() and (event as InputEventKey).keycode == KEY_F9:
		toggle_breakpoint()
		accept_event()


func toggle_breakpoint() -> void:
	for id: int in get_selected_ids():
		if not breakpoints.erase(id):
			breakpoints[id] = true
	if debugger != null:
		debugger.send_breakpoints(breakpoints.keys())
	rebuild()


func _on_node_ran(id: int, variables: Dictionary) -> void:
	_highlights[id] = HIGHLIGHT_SECONDS
	var lines: PackedStringArray = PackedStringArray()
	for key: String in variables:
		lines.append("%s = %s" % [key, variables[key]])
	_variables.text = "\n".join(lines) if not lines.is_empty() else "No variables yet."


func _on_stopped(id: int) -> void:
	_continue.disabled = false
	_highlights[id] = 1000.0
	select([id] as Array[int])


func _process(delta: float) -> void:
	for id: int in _highlights.keys():
		_highlights[id] -= delta
		var box: GraphNode = edit.get_node_or_null(str(id)) as GraphNode
		if box != null:
			box.self_modulate = Color.WHITE.lerp(Color(1.8, 1.7, 0.6), clampf(_highlights[id] / HIGHLIGHT_SECONDS, 0.0, 1.0))
		if _highlights[id] <= 0.0 or (_continue.disabled and _highlights[id] > HIGHLIGHT_SECONDS):
			_highlights.erase(id)
			if box != null:
				box.self_modulate = Color.WHITE
