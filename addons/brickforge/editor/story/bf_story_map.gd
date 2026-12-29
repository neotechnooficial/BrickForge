@tool
class_name BFStoryMap
extends VBoxContainer
## Chart of all levels. A line means: finish this level first. Columns are episodes.

signal level_requested(id: StringName)

const COLUMN: float = 340.0
const ROW: float = 190.0

var undo_redo: EditorUndoRedoManager
var history: BFEditHistory
var edit: GraphEdit = GraphEdit.new()
var changed: Array[BFLevelDef] = []

var _side: VBoxContainer = VBoxContainer.new()
var _status: Label
var _suggest: BFSuggest = BFSuggest.new()
var _selected: StringName = &""


func _ready() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	history = BFEditHistory.new(undo_redo)
	history.context = self
	add_child(BFEditorUI.row([
		BFEditorUI.button("Save", save), BFEditorUI.button("Undo", history.undo),
		BFEditorUI.label("Drag from a level to the next one. Drop a level in another column to change its episode. Double-click opens it.", true),
	]))
	var split: HSplitContainer = HSplitContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(split)
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit.right_disconnects = true
	edit.show_arrange_button = false
	edit.connection_request.connect(func(from: StringName, _port: int, to: StringName, _to_port: int) -> void: connect_levels(from, to))
	edit.disconnection_request.connect(func(_from: StringName, _port: int, to: StringName, _to_port: int) -> void: connect_levels(&"", to))
	edit.node_selected.connect(func(node: Node) -> void: _show_level(StringName(String(node.name))))
	edit.end_node_move.connect(func() -> void: _on_moved.call_deferred())
	split.add_child(edit)
	edit.set_deferred(&"scroll_offset", Vector2(-20.0, -60.0))
	var scroll: ScrollContainer = BFEditorUI.scroll(_side)
	scroll.custom_minimum_size.x = 330.0 * BFEditorUI.scale()
	split.add_child(scroll)
	_status = BFEditorUI.label("", true)
	add_child(_status)
	refresh()


static func get_levels() -> Array[BFLevelDef]:
	var result: Array[BFLevelDef] = []
	for id: StringName in BF.api.content.get_ids(&"levels"):
		var def: BFLevelDef = BF.api.content.get_item(&"levels", id) as BFLevelDef
		if def.unlock.kind != BFUnlockRule.Kind.CUSTOM:
			result.append(def)
	result.sort_custom(func(a: BFLevelDef, b: BFLevelDef) -> bool: return a.order < b.order)
	return result


## Names of the episodes in story order.
static func get_episodes() -> PackedStringArray:
	var result: PackedStringArray = PackedStringArray()
	for def: BFLevelDef in get_levels():
		if def.episode not in result:
			result.append(def.episode)
	return result


func refresh() -> void:
	edit.clear_connections()
	for child: Node in edit.get_children():
		if child is GraphElement:
			edit.remove_child(child)
			child.queue_free()
	var episodes: PackedStringArray = get_episodes()
	var rows: Dictionary[String, int] = {}
	for index: int in episodes.size():
		var frame: GraphNode = GraphNode.new()
		frame.title = "Episode: %s" % (episodes[index] if not episodes[index].is_empty() else "(no name)")
		frame.position_offset = Vector2(index * COLUMN, 0.0)
		frame.custom_minimum_size.x = COLUMN - 40.0
		frame.draggable = false
		frame.selectable = false
		frame.name = "Episode_%d" % index
		edit.add_child(frame)
	for def: BFLevelDef in get_levels():
		var node: GraphNode = GraphNode.new()
		node.name = String(def.id)
		node.title = "%d. %s%s" % [def.order, def.display_name, " *" if def in changed else ""]
		node.position_offset = Vector2(episodes.find(def.episode) * COLUMN + 30.0, 90.0 + rows.get(def.episode, 0) * ROW)
		rows[def.episode] = rows.get(def.episode, 0) + 1
		var text: PackedStringArray = PackedStringArray(["%d sections" % def.sections.size(), BFMenuActions.explain_lock(def.unlock) if def.unlock.kind != BFUnlockRule.Kind.START else "Open from the start"])
		if not def.intro.is_empty():
			text.append("▶ %s" % def.intro)
		if not def.outro.is_empty():
			text.append("■ %s" % def.outro)
		if def.is_bonus:
			text.append("Bonus level")
		node.add_child(BFEditorUI.label("\n".join(text), true))
		node.set_slot(0, true, 0, Color("4db8ff"), true, 0, Color("f2b705"))
		node.gui_input.connect(func(event: InputEvent) -> void:
			var click: InputEventMouseButton = event as InputEventMouseButton
			if click != null and click.double_click:
				level_requested.emit(def.id))
		edit.add_child(node)
	for def: BFLevelDef in get_levels():
		if def.unlock.kind == BFUnlockRule.Kind.STORY and edit.has_node(NodePath(String(def.unlock.level))):
			edit.connect_node(def.unlock.level, 0, def.id, 0)
	_show_level(_selected)


func _change(def: BFLevelDef, property: StringName, value: Variant) -> void:
	_mark(def)
	history.set_value("Change %s" % def.display_name, def, property, value, func() -> void: refresh.call_deferred())


func _mark(def: BFLevelDef) -> void:
	if def not in changed:
		changed.append(def)


## The second level opens after the first one. An empty first level opens it from the start.
func connect_levels(first: StringName, second: StringName) -> void:
	var def: BFLevelDef = BF.api.content.get_item(&"levels", second) as BFLevelDef
	if first == second or _leads_to(second, first):
		_status.text = "That would be a circle: nobody could ever start."
		return
	var rule: BFUnlockRule = BFUnlockRule.new()
	rule.kind = BFUnlockRule.Kind.START if first.is_empty() else BFUnlockRule.Kind.STORY
	rule.level = first
	_change(def, &"unlock", rule)


static func _leads_to(from: StringName, to: StringName) -> bool:
	var seen: Array[StringName] = []
	var at: StringName = to
	while not at.is_empty() and at not in seen:
		if at == from:
			return true
		seen.append(at)
		var def: BFLevelDef = BF.api.content.get_item(&"levels", at) as BFLevelDef
		at = def.unlock.level if def != null and def.unlock.kind == BFUnlockRule.Kind.STORY else &""
	return false


## New places decide about episode and order.
func _on_moved() -> void:
	var episodes: PackedStringArray = get_episodes()
	var places: Array[Array] = []
	for def: BFLevelDef in get_levels():
		var node: GraphNode = edit.get_node_or_null(NodePath(String(def.id))) as GraphNode
		if node != null:
			var column: int = clampi(roundi((node.position_offset.x - 30.0) / COLUMN), 0, episodes.size())
			places.append([def, column, node.position_offset.y])
	arrange(places, episodes)


## [param places] holds [level, column, height]. A column behind the last one starts a new episode.
func arrange(places: Array[Array], episodes: PackedStringArray) -> void:
	places.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1] or (a[1] == b[1] and a[2] < b[2]))
	var before: Array[Array] = []
	var after: Array[Array] = []
	for index: int in places.size():
		var def: BFLevelDef = places[index][0]
		var column: int = places[index][1]
		var episode: String = episodes[column] if column < episodes.size() else "Episode %d" % (column + 1)
		if def.episode != episode or def.order != index + 1:
			before.append([def, def.episode, def.order])
			after.append([def, episode, index + 1])
			_mark(def)
	if after.is_empty():
		refresh()
		return
	history.commit("Arrange story", _apply.bind(after), _apply.bind(before))


func _apply(values: Array[Array]) -> void:
	for entry: Array in values:
		var def: BFLevelDef = entry[0]
		def.episode = entry[1]
		def.order = entry[2]
	refresh.call_deferred()


func _show_level(id: StringName) -> void:
	_selected = id
	BFEditorUI.clear(_side)
	var def: BFLevelDef = BF.api.content.get_item(&"levels", id) as BFLevelDef
	if def == null:
		_side.add_child(BFEditorUI.label("Click a level.", true))
		return
	_side.add_child(BFEditorUI.heading(def.display_name))
	var panel: BFPropertyPanel = BFPropertyPanel.new()
	panel.suggest = _suggest.get_options
	_side.add_child(panel)
	var shown: Array[StringName] = [&"display_name", &"description", &"episode", &"is_bonus", &"intro", &"outro", &"unlock", &"unlock_characters"]
	var hidden: Array[StringName] = []
	for property: Dictionary in BFPropertyPanel.list_properties(def):
		if StringName(str(property["name"])) not in shown:
			hidden.append(StringName(str(property["name"])))
	panel.show_object(def, hidden, false)
	panel.value_changed.connect(func(property: StringName, value: Variant) -> void: _change(def, property, value))


func save() -> void:
	for def: BFLevelDef in changed:
		if not def.resource_path.is_empty():
			BFEditorUI.save_resource(def, def.resource_path)
	_status.text = "Saved %d levels" % changed.size()
	changed.clear()
	refresh()
