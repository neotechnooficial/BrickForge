@tool
class_name BFScreenFlowPage
extends VBoxContainer
## Shows which button opens which screen. Drag from a button to another screen to connect them.

signal open_requested(id: StringName)

var undo_redo: EditorUndoRedoManager
var history: BFEditHistory
var edit: GraphEdit = GraphEdit.new()
## Copies of the screens that are being edited.
var screens: Dictionary[StringName, BFScreenData] = {}
var changed: Array[StringName] = []

var _status: Label
var _side: VBoxContainer = VBoxContainer.new()
## Screen -> buttons in the order of their ports.
var _buttons: Dictionary[StringName, Array] = {}
var _selected: StringName = &""
var _suggest: BFSuggest = BFSuggest.new()


func _ready() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	history = BFEditHistory.new(undo_redo)
	history.context = self
	add_child(BFEditorUI.row([
		BFEditorUI.button("Save", save), BFEditorUI.button("Arrange", arrange), BFEditorUI.button("Reload", load_screens, "Forget changes"),
		BFEditorUI.label("Drag from a button to a screen. Right click a line to remove it. Double-click a screen to edit it.", true),
	]))
	var split: HSplitContainer = HSplitContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(split)
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit.right_disconnects = true
	edit.connection_request.connect(func(from: StringName, port: int, to: StringName, _to_port: int) -> void: connect_button(from, port, to))
	edit.disconnection_request.connect(func(from: StringName, port: int, _to: StringName, _to_port: int) -> void: connect_button(from, port, &""))
	edit.node_selected.connect(func(node: Node) -> void: _show_screen(StringName(String(node.name))))
	edit.end_node_move.connect(_store_positions)
	split.add_child(edit)
	var scroll: ScrollContainer = BFEditorUI.scroll(_side)
	scroll.custom_minimum_size.x = 320.0 * BFEditorUI.scale()
	split.add_child(scroll)
	_status = BFEditorUI.label("", true)
	add_child(_status)
	load_screens()


func load_screens() -> void:
	screens.clear()
	changed.clear()
	for id: StringName in BF.api.content.get_ids(&"screens"):
		screens[id] = BF.api.content.get_item(&"screens", id).duplicate(true) as BFScreenData
	rebuild()
	if screens.values().all(func(screen: BFScreenData) -> bool: return screen.flow_position == Vector2.ZERO):
		arrange()


static func get_buttons(screen: BFScreenData) -> Array[BFWidgetData]:
	var result: Array[BFWidgetData] = []
	var open_list: Array[BFWidgetData] = screen.widgets.duplicate()
	while not open_list.is_empty():
		var data: BFWidgetData = open_list.pop_front()
		if data.type == &"core.button":
			result.append(data)
		open_list.append_array(data.children)
	return result


func rebuild() -> void:
	edit.clear_connections()
	for child: Node in edit.get_children():
		if child is GraphNode:
			edit.remove_child(child)
			child.queue_free()
	_buttons.clear()
	for id: StringName in screens:
		var screen: BFScreenData = screens[id]
		var node: GraphNode = GraphNode.new()
		node.name = String(id)
		node.title = screen.display_name + (" *" if id in changed else "")
		node.position_offset = screen.flow_position
		node.gui_input.connect(func(event: InputEvent) -> void:
			var button: InputEventMouseButton = event as InputEventMouseButton
			if button != null and button.double_click:
				open_requested.emit(id))
		var info: Label = BFEditorUI.label("%s%s" % [screen.transition, ", pauses" if screen.pauses_game else ""], true)
		node.add_child(info)
		node.set_slot(0, true, 0, Color("4db8ff"), false, 0, Color.WHITE)
		_buttons[id] = get_buttons(screen)
		for index: int in _buttons[id].size():
			var data: BFWidgetData = _buttons[id][index]
			var action: String = data.properties.get(&"action", "")
			var text: Label = BFEditorUI.label("%s%s" % [data.properties.get(&"text", data.name), "" if action.begins_with("goto:") else "  (%s)" % action])
			text.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			node.add_child(text)
			node.set_slot(index + 1, false, 0, Color.WHITE, true, 0, Color("f2b705"))
		edit.add_child(node)
	for id: StringName in screens:
		for index: int in _buttons[id].size():
			var action: String = (_buttons[id][index] as BFWidgetData).properties.get(&"action", "")
			var target: StringName = StringName(action.get_slice(";", 0).trim_prefix("goto:"))
			if action.begins_with("goto:") and screens.has(target):
				edit.connect_node(id, index, target, 0)
	_show_screen(_selected)


## Lets a button open a screen. An empty target makes it do nothing.
func connect_button(from: StringName, port: int, target: StringName) -> void:
	var data: BFWidgetData = _buttons[from][port]
	var values: Dictionary[StringName, Variant] = data.properties.duplicate()
	values[&"action"] = "goto:%s" % target if not target.is_empty() else ""
	_change(from, data, &"properties", values)


func _change(id: StringName, object: Object, property: StringName, value: Variant) -> void:
	if id not in changed:
		changed.append(id)
	history.set_value("Change %s" % id, object, property, value, func() -> void: rebuild.call_deferred())


func _show_screen(id: StringName) -> void:
	_selected = id
	BFEditorUI.clear(_side)
	if not screens.has(id):
		_side.add_child(BFEditorUI.label("Click a screen.", true))
		return
	var screen: BFScreenData = screens[id]
	_suggest.extra[&"first_focus"] = func() -> PackedStringArray: return PackedStringArray(screen.widgets.map(func(data: BFWidgetData) -> String: return data.name))
	_suggest.extra[&"back_action"] = BFWidgetPage.get_actions
	_side.add_child(BFEditorUI.heading(screen.display_name))
	_side.add_child(BFEditorUI.button("Edit this screen", func() -> void: open_requested.emit(id)))
	var panel: BFPropertyPanel = BFPropertyPanel.new()
	panel.suggest = _suggest.get_options
	_side.add_child(panel)
	panel.show_object(screen, [&"id", &"display_name", &"widgets", &"flow_position", &"background", &"background_level"] as Array[StringName])
	panel.value_changed.connect(func(property: StringName, value: Variant) -> void: _change(id, screen, property, value))
	for data: BFWidgetData in _buttons[id]:
		_side.add_child(BFEditorUI.heading(data.name))
		var links: BFPropertyPanel = BFPropertyPanel.new()
		links.suggest = func(field: StringName) -> PackedStringArray:
			if field == &"action":
				return BFWidgetPage.get_actions()
			return PackedStringArray(screen.widgets.map(func(other: BFWidgetData) -> String: return other.name))
		var fields: Array[Dictionary] = []
		for field: String in ["action", "focus_up", "focus_down", "focus_left", "focus_right"]:
			fields.append({"name": field, "type": TYPE_STRING, "usage": PROPERTY_USAGE_EDITOR})
		_side.add_child(links)
		links.show_properties(fields, func(field: StringName) -> Variant: return data.properties.get(field, ""))
		links.value_changed.connect(func(field: StringName, value: Variant) -> void:
			var values: Dictionary[StringName, Variant] = data.properties.duplicate()
			values[field] = value
			_change(id, data, &"properties", values))


func _store_positions() -> void:
	for child: Node in edit.get_children():
		var node: GraphNode = child as GraphNode
		if node != null and screens.has(StringName(String(node.name))):
			screens[StringName(String(node.name))].flow_position = node.position_offset


## Columns by the number of clicks from the title screen.
func arrange() -> void:
	var column_of: Dictionary[StringName, int] = {}
	var open_list: Array[StringName] = []
	for start: StringName in [&"title", &"pause", &"results"] as Array[StringName]:
		if screens.has(start):
			column_of[start] = 0
			open_list.append(start)
	while not open_list.is_empty():
		var id: StringName = open_list.pop_front()
		for data: BFWidgetData in get_buttons(screens[id]):
			var target: StringName = StringName(str(data.properties.get(&"action", "")).trim_prefix("goto:"))
			if screens.has(target) and not column_of.has(target):
				column_of[target] = column_of[id] + 1
				open_list.append(target)
	# The level select opens after choosing a save, without a button.
	if screens.has(&"level_select") and not column_of.has(&"level_select"):
		column_of[&"level_select"] = 2
		for data: BFWidgetData in get_buttons(screens[&"level_select"]):
			var target: StringName = StringName(str(data.properties.get(&"action", "")).trim_prefix("goto:"))
			if screens.has(target) and not column_of.has(target):
				column_of[target] = 3
	var heights: Dictionary[int, float] = {}
	for id: StringName in screens:
		var column: int = column_of.get(id, 4)
		screens[id].flow_position = Vector2(40.0 + column * 320.0, 40.0 + heights.get(column, 0.0))
		heights[column] = heights.get(column, 0.0) + 100.0 + get_buttons(screens[id]).size() * 30.0
	rebuild()


func save() -> void:
	var folder: String = BF.api.config.content_root.path_join(BFContent.FOLDERS[&"screens"])
	var count: int = 0
	for id: StringName in changed.duplicate():
		var stored: Resource = BF.api.content.get_item(&"screens", id)
		var path: String = stored.resource_path if not stored.resource_path.is_empty() else "%s/%s.tres" % [folder, id]
		if BFEditorUI.save_resource(screens[id], path) == OK:
			BF.api.content.add(&"screens", screens[id])
			changed.erase(id)
			count += 1
	if BFEditorHost.instance != null:
		BFEditorHost.instance.refresh_content()
	_status.text = "Saved %d screens" % count
	load_screens()
