@tool
class_name BFWidgetPage
extends BFOverridePage
## Visual editor for everything made of widgets: HUD layouts and menu screens.

var canvas: BFWidgetCanvas = BFWidgetCanvas.new()

var _tree: Tree = Tree.new()
var _properties: VBoxContainer = VBoxContainer.new()
var _data: VBoxContainer = VBoxContainer.new()
var _animations: VBoxContainer = VBoxContainer.new()
var _settings: VBoxContainer = VBoxContainer.new()
var _tabs: TabContainer = TabContainer.new()
var _add_menu: MenuButton = MenuButton.new()
var _is_selecting: bool = false


func setup_widgets(content_category: StringName, noun: String) -> void:
	if BFBinding.preview.is_empty():
		BFBinding.preview = BFPreviewData.make()
	_suggest.extra[&"action"] = get_actions
	_suggest.extra[&"items"] = func() -> PackedStringArray: return PackedStringArray(["menu.slots", "menu.levels", "shop.tabs", "shop.items", "extras.list", "collection.parts", "collection.levels", "workshop.slots", "workshop.parts"])
	_suggest.extra[&"option"] = func() -> PackedStringArray: return PackedStringArray(BFOptions.DEFAULTS.keys())
	_suggest.extra[&"visible_if"] = func() -> PackedStringArray: return PackedStringArray(["boss.active", "level.stud_target > 0", "!level.free_play", "player.health_share <= 0.25", "player.vehicle", "arena.active"])
	for field: StringName in [&"first_focus", &"focus_up", &"focus_down", &"focus_left", &"focus_right"] as Array[StringName]:
		_suggest.extra[field] = func() -> PackedStringArray: return PackedStringArray(get_all_widgets().map(func(data: BFWidgetData) -> String: return data.name))
	_suggest.extra[&"background_level"] = func() -> PackedStringArray: return PackedStringArray(BF.api.content.get_ids(&"levels"))
	setup_page(content_category, noun)
	_make_toolbar()
	var split: HSplitContainer = HSplitContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(split)
	var left: VSplitContainer = VSplitContainer.new()
	split.add_child(left)
	library.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(library)
	_tree.hide_root = true
	_tree.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tree.item_selected.connect(func() -> void:
		if not _is_selecting:
			select(_tree.get_selected().get_metadata(0) as BFWidgetData))
	left.add_child(_tree)
	var right: HSplitContainer = HSplitContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.add_child(right)
	canvas.size_flags_stretch_ratio = 2.0
	canvas.selected.connect(func(data: BFWidgetData) -> void: select(data))
	canvas.placed.connect(place)
	canvas.delete_pressed.connect(remove_selected)
	canvas.duplicate_pressed.connect(duplicate_selected)
	right.add_child(canvas)
	_tabs.custom_minimum_size.x = 380.0 * BFEditorUI.scale()
	right.add_child(_tabs)
	for entry: Array in [["Element", _properties], ["Data", _data], ["Animation", _animations], [noun.capitalize(), _settings]]:
		var scroll: ScrollContainer = BFEditorUI.scroll(entry[1] as Control)
		scroll.name = str(entry[0])
		_tabs.add_child(scroll)
	add_child(_status)
	open_first()


func _make_toolbar() -> void:
	var bar: HFlowContainer = HFlowContainer.new()
	add_child(bar)
	bar.add_child(_title)
	bar.add_child(BFEditorUI.button("Save", save))
	_add_menu.text = "Add ▾"
	_add_menu.flat = false
	var popup: PopupMenu = _add_menu.get_popup()
	var group: String = ""
	var entries: Array[Array] = BFWidgetPalette.get_entries()
	for index: int in entries.size():
		if entries[index][0] != group:
			group = entries[index][0]
			popup.add_separator(group)
		popup.add_item(str(entries[index][1]), index)
	popup.id_pressed.connect(func(index: int) -> void: add_widget((entries[index][2] as Callable).call() as BFWidgetData))
	bar.add_child(_add_menu)
	bar.add_child(BFEditorUI.button("Duplicate", duplicate_selected, "Ctrl+D"))
	bar.add_child(BFEditorUI.button("Delete", remove_selected, "Del"))
	bar.add_child(BFEditorUI.button("▲", move_selected.bind(1), "One step to the front"))
	bar.add_child(BFEditorUI.button("▼", move_selected.bind(-1), "One step to the back"))
	var aspects: PackedStringArray = PackedStringArray(BFWidgetCanvas.ASPECTS.keys())
	bar.add_child(BFEditorUI.option(aspects, 0, func(index: int) -> void: canvas.aspect = aspects[index]))
	var safe: CheckBox = CheckBox.new()
	safe.text = "Safe area"
	safe.tooltip_text = "Some televisions cut off what lies outside"
	safe.toggled.connect(func(on: bool) -> void: canvas.show_safe_area = on)
	bar.add_child(safe)


func get_widgets() -> Array[BFWidgetData]:
	return item.get(&"widgets")


## All widgets, also those inside panels.
func get_all_widgets() -> Array[BFWidgetData]:
	var result: Array[BFWidgetData] = []
	var open_list: Array[BFWidgetData] = get_widgets().duplicate()
	while not open_list.is_empty():
		var data: BFWidgetData = open_list.pop_front()
		result.append(data)
		open_list.append_array(data.children)
	return result


## Actions for buttons, with all screens and levels.
static func get_actions() -> PackedStringArray:
	var result: PackedStringArray = PackedStringArray(["back", "close", "continue", "leave_level", "leave_player", "title", "quit", "buy_all", "code_enter", "code_delete", "super_story", "reset_controls", "workshop_name", "workshop_save"])
	for id: StringName in BF.api.content.get_ids(&"screens"):
		result.append("goto:%s" % id)
	for id: StringName in BF.api.content.get_ids(&"levels"):
		result.append("play:%s" % id)
	return result


func _show_item() -> void:
	canvas.current = null


func select(data: BFWidgetData) -> void:
	canvas.current = data
	_refresh_panels()
	_mark_in_tree(_tree.get_root())


func _refresh() -> void:
	if canvas.current != null and canvas.current not in get_all_widgets():
		canvas.current = null
	_show_canvas()
	_tree.clear()
	_fill_tree(_tree.create_item(), get_widgets())
	_refresh_panels()
	BFEditorUI.clear(_settings)
	make_panel(_settings, item, [&"id", &"widgets", &"flow_position"] as Array[StringName])


## Override to set colors and sizes.
func _show_canvas() -> void:
	canvas.show_widgets(get_widgets(), BFHud.find_theme())


func _fill_tree(parent: TreeItem, list: Array[BFWidgetData]) -> void:
	# The front element comes first, like in drawing programs.
	for index: int in range(list.size() - 1, -1, -1):
		var data: BFWidgetData = list[index]
		var entry: TreeItem = _tree.create_item(parent)
		entry.set_text(0, data.name if not data.name.is_empty() else String(data.type))
		entry.set_tooltip_text(0, String(data.type))
		entry.set_metadata(0, data)
		_fill_tree(entry, data.children)
	if parent == _tree.get_root():
		_mark_in_tree(parent)


func _mark_in_tree(entry: TreeItem) -> void:
	if entry == null:
		return
	for child: TreeItem in entry.get_children():
		if child.get_metadata(0) == canvas.current and canvas.current != null:
			_is_selecting = true
			child.select(0)
			_is_selecting = false
		_mark_in_tree(child)


func _refresh_panels() -> void:
	for box: VBoxContainer in [_properties, _data, _animations] as Array[VBoxContainer]:
		BFEditorUI.clear(box)
	var data: BFWidgetData = canvas.current
	if data == null:
		for box: VBoxContainer in [_properties, _data, _animations] as Array[VBoxContainer]:
			box.add_child(BFEditorUI.label("Click an element.", true))
		return
	make_panel(_properties, data, [&"type", &"properties", &"bindings", &"animations", &"children"] as Array[StringName])
	var sample: BFWidget = BF.api.hud.create_widget(data.type)
	if sample == null:
		return
	_properties.add_child(BFEditorUI.heading(String(data.type).get_slice(".", 1).capitalize()))
	var defaults: Dictionary[StringName, Variant] = {}
	var fields: Array[Dictionary] = BFPropertyPanel.list_properties(sample)
	for field: Dictionary in fields:
		defaults[StringName(str(field["name"]))] = sample.get(StringName(str(field["name"])))
	var panel: BFPropertyPanel = BFPropertyPanel.new()
	panel.suggest = _suggest.get_options
	_properties.add_child(panel)
	panel.show_properties(fields, func(id: StringName) -> Variant: return data.properties.get(id, defaults.get(id)), [] as Array[StringName], BFPropertyPanel.get_docs(sample.get_script() as Script))
	panel.value_changed.connect(func(id: StringName, value: Variant) -> void: set_property(id, value))
	sample.free()
	_fill_data(data, fields)
	_fill_animations(data)


func set_property(id: StringName, value: Variant) -> void:
	var values: Dictionary[StringName, Variant] = canvas.current.properties.duplicate()
	values[id] = value
	change(canvas.current, &"properties", values)


# --- Data --------------------------------------------------------------------------------------

func _fill_data(data: BFWidgetData, fields: Array[Dictionary]) -> void:
	_data.add_child(BFEditorUI.label("A property can follow the game. Texts may contain {level.studs|number}.", true))
	var paths: PackedStringArray = BFPreviewData.get_paths()
	for field: Dictionary in fields:
		var id: StringName = field["name"]
		var input: LineEdit = LineEdit.new()
		input.text = data.bindings.get(id, "")
		input.placeholder_text = "fixed value"
		input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		input.text_submitted.connect(func(text: String) -> void: bind(id, text))
		input.focus_exited.connect(func() -> void: bind(id, input.text))
		var title: Label = BFEditorUI.label(String(id).capitalize())
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var menu: MenuButton = MenuButton.new()
		menu.text = "▾"
		menu.about_to_popup.connect(func() -> void:
			menu.get_popup().clear()
			for path: String in paths:
				menu.get_popup().add_item(path)
			menu.get_popup().max_size.y = 500)
		menu.get_popup().index_pressed.connect(func(index: int) -> void: bind(id, paths[index]))
		_data.add_child(BFEditorUI.row([title, input, menu]))


## Lets a property follow a data path. An empty path removes the binding.
func bind(id: StringName, path: String) -> void:
	var data: BFWidgetData = canvas.current
	if data == null or data.bindings.get(id, "") == path.strip_edges():
		return
	var bindings: Dictionary[StringName, String] = data.bindings.duplicate()
	if path.strip_edges().is_empty():
		bindings.erase(id)
	else:
		bindings[id] = path.strip_edges()
	change(data, &"bindings", bindings)


# --- Animation ---------------------------------------------------------------------------------

func _fill_animations(data: BFWidgetData) -> void:
	var presets: Dictionary[String, Array] = BFWidgetAnimation.get_presets()
	var add: MenuButton = MenuButton.new()
	add.text = "Add animation ▾"
	add.flat = false
	for title: String in presets:
		add.get_popup().add_item(title)
	add.get_popup().index_pressed.connect(func(index: int) -> void: add_animation(presets.keys()[index]))
	_animations.add_child(add)
	var states: PackedStringArray = PackedStringArray(["idle", "change", "increase", "decrease", "show", "hide"])
	for index: int in data.animations.size():
		var animation: BFWidgetAnimation = data.animations[index]
		var seconds: SpinBox = SpinBox.new()
		seconds.min_value = 0.05
		seconds.max_value = 5.0
		seconds.step = 0.05
		seconds.suffix = "s"
		seconds.set_value_no_signal(animation.seconds)
		seconds.value_changed.connect(func(value: float) -> void: change_animation(index, &"seconds", value))
		_animations.add_child(BFEditorUI.row([
			BFEditorUI.label("On"), BFEditorUI.option(states, states.find(animation.state), func(state: int) -> void: change_animation(index, &"state", states[state])),
			seconds, BFEditorUI.button("▶", play_animation.bind(index), "Play"), BFEditorUI.button("×", remove_animation.bind(index), "Remove"),
		]))
		for number: int in animation.keys.size():
			_animations.add_child(_make_key_row(index, number, animation.keys[number]))
		_animations.add_child(BFEditorUI.button("Add key", func() -> void: change_keys(index, func(keys: Array[Dictionary]) -> void: keys.append({"t": 1.0}))))
		_animations.add_child(HSeparator.new())


func _make_key_row(index: int, number: int, key: Dictionary) -> Control:
	var grid: GridContainer = GridContainer.new()
	grid.columns = 4
	var fields: Array[Array] = [["Time %", "t", 0.0, 100.0], ["Turn °", "rotation", 0.0, 1.0], ["Move x", "x", 0.0, 1.0], ["Move y", "y", 0.0, 1.0], ["Size %", "scale", 100.0, 100.0], ["Frame", "frame", -1.0, 1.0]]
	for field: Array in fields:
		var spin: SpinBox = SpinBox.new()
		spin.min_value = -2000.0
		spin.max_value = 2000.0
		spin.step = 1.0
		var current: float = field[2]
		match str(field[1]):
			"x":
				current = (key.get("offset", Vector2.ZERO) as Vector2).x
			"y":
				current = (key.get("offset", Vector2.ZERO) as Vector2).y
			"scale":
				current = (key.get("scale", Vector2.ONE) as Vector2).x * 100.0
			_:
				if key.has(field[1]):
					current = float(str(key[field[1]])) * float(field[3])
		spin.set_value_no_signal(current)
		spin.value_changed.connect(func(value: float) -> void: change_keys(index, func(keys: Array[Dictionary]) -> void: _set_key(keys[number], str(field[1]), value)))
		grid.add_child(BFEditorUI.label(str(field[0]), true))
		grid.add_child(spin)
	var color: ColorPickerButton = ColorPickerButton.new()
	color.color = key.get("color", Color.WHITE)
	color.custom_minimum_size = Vector2(50.0, 24.0)
	color.popup_closed.connect(func() -> void: change_keys(index, func(keys: Array[Dictionary]) -> void: keys[number]["color"] = color.color))
	grid.add_child(BFEditorUI.label("Color", true))
	grid.add_child(color)
	grid.add_child(BFEditorUI.button("Remove key", func() -> void: change_keys(index, func(keys: Array[Dictionary]) -> void: keys.remove_at(number))))
	return grid


static func _set_key(key: Dictionary, field: String, value: float) -> void:
	match field:
		"t":
			key["t"] = clampf(value * 0.01, 0.0, 1.0)
		"x", "y":
			var offset: Vector2 = key.get("offset", Vector2.ZERO)
			offset[0 if field == "x" else 1] = value
			key["offset"] = offset
		"scale":
			key["scale"] = Vector2.ONE * value * 0.01
		"frame":
			if value < 0.0:
				key.erase("frame")
			else:
				key["frame"] = int(value)
		_:
			key[field] = value


func add_animation(preset: String) -> void:
	var animation: BFWidgetAnimation = BFWidgetAnimation.new()
	animation.keys.assign(BFWidgetAnimation.get_presets()[preset].duplicate(true))
	var states: Dictionary[String, String] = {"Fade in": "show", "Drop in": "show", "Fade out": "hide", "Slide out": "hide", "Pulse": "idle", "Shake": "decrease", "Flash red": "decrease"}
	animation.state = states.get(preset, "change")
	animation.seconds = 1.0 if preset == "Pulse" else 0.35
	change(canvas.current, &"animations", canvas.current.animations + ([animation] as Array[BFWidgetAnimation]))


func remove_animation(index: int) -> void:
	var list: Array[BFWidgetAnimation] = canvas.current.animations.duplicate()
	list.remove_at(index)
	change(canvas.current, &"animations", list)


func change_animation(index: int, property: StringName, value: Variant) -> void:
	change(canvas.current.animations[index], property, value)


func change_keys(index: int, edit: Callable) -> void:
	var keys: Array[Dictionary] = canvas.current.animations[index].keys.duplicate(true)
	edit.call(keys)
	keys.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.get("t", 0.0)) < float(b.get("t", 0.0)))
	change_animation(index, &"keys", keys)


func play_animation(index: int) -> void:
	var widget: BFWidget = canvas.get_widget(canvas.current)
	if widget != null:
		widget.play_state(canvas.current.animations[index].state)


# --- Changing the list -------------------------------------------------------------------------

## The list that holds a widget: the page itself or a panel.
func _find_owner(data: BFWidgetData) -> Array:
	if data in get_widgets():
		return [item, &"widgets"]
	for other: BFWidgetData in get_all_widgets():
		if data in other.children:
			return [other, &"children"]
	return []


func _change_list(place: Array, edit: Callable) -> void:
	var holder: Object = place[0]
	var list: Array[BFWidgetData] = (holder.get(place[1] as StringName) as Array[BFWidgetData]).duplicate()
	edit.call(list)
	change(holder, place[1] as StringName, list)


## New widgets go into the selected panel, or on top of everything.
func add_widget(data: BFWidgetData) -> void:
	var names: Array = get_all_widgets().map(func(other: BFWidgetData) -> String: return other.name)
	var base: String = data.name
	var number: int = 2
	while data.name in names:
		data.name = "%s %d" % [base, number]
		number += 1
	var place: Array = [canvas.current, &"children"] if canvas.current != null and canvas.current.type == &"core.panel" else [item, &"widgets"]
	canvas.current = data
	_change_list(place, func(list: Array[BFWidgetData]) -> void: list.append(data))


func duplicate_selected() -> void:
	if canvas.current == null:
		return
	var place: Array = _find_owner(canvas.current)
	var copy: BFWidgetData = canvas.current.duplicate(true) as BFWidgetData
	copy.name += " copy"
	copy.offset += Vector2(16.0, 16.0)
	canvas.current = copy
	_change_list(place, func(list: Array[BFWidgetData]) -> void: list.append(copy))


func remove_selected() -> void:
	if canvas.current == null:
		return
	var data: BFWidgetData = canvas.current
	_change_list(_find_owner(data), func(list: Array[BFWidgetData]) -> void: list.erase(data))


func move_selected(direction: int) -> void:
	if canvas.current == null:
		return
	var data: BFWidgetData = canvas.current
	_change_list(_find_owner(data), func(list: Array[BFWidgetData]) -> void:
		var index: int = list.find(data)
		list.remove_at(index)
		list.insert(clampi(index + direction, 0, list.size()), data))


func place(data: BFWidgetData, offset: Vector2, extent: Vector2) -> void:
	var old: Array[Vector2] = [data.offset, data.size]
	history.commit("Move %s" % data.name, _put.bind(data, offset, extent), _put.bind(data, old[0], old[1]))


func _put(data: BFWidgetData, offset: Vector2, extent: Vector2) -> void:
	data.offset = offset
	data.size = extent
	queue_refresh()
