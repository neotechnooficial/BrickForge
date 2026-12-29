@tool
class_name BFBrickWorkshop
extends HSplitContainer
## Part palette, 3D view and the panel for selected bricks. Used to build props and vehicles.

signal bricks_changed
signal status_changed(text: String)
## Groups, lamps or sockets of the prop changed.
signal structure_changed

var prop: BFPropData
var history: BFEditHistory
var tool: BFBrickTool = BFBrickTool.new()
var view: BFEditor3DView = BFEditor3DView.new()
var palette: BFPartPalette = BFPartPalette.new()
## Panel with the actions for selected bricks. The page places it in its tabs.
var selection_panel: VBoxContainer = VBoxContainer.new()
## More rows of buttons for the selection: [[title, action, tooltip], ...] per row.
var extra_actions: Array[Array] = []

var _right: HSplitContainer = HSplitContainer.new()
var _preview: BFPropVisual
var _paint_bar: BFPaintBar
var _position_fields: Array[SpinBox] = []


func _init(edit_history: BFEditHistory) -> void:
	history = edit_history
	size_flags_vertical = Control.SIZE_EXPAND_FILL


func _ready() -> void:
	add_child(palette)
	_right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(_right)
	var middle: VBoxContainer = VBoxContainer.new()
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	middle.size_flags_stretch_ratio = 3.0
	_right.add_child(middle)
	_paint_bar = BFPaintBar.new(tool.brush)
	_paint_bar.add_child(BFEditorUI.button("Remove paint", tool.clear_paint, "From the selected bricks, or from all bricks"))
	_paint_bar.visible = false
	middle.add_child(_paint_bar)
	middle.add_child(view)
	tool.mode_changed.connect(func() -> void: _paint_bar.visible = tool.mode == BFBrickTool.Mode.DRAW)
	add_child(tool)
	tool.selection_changed.connect(refresh_selection)
	tool.bricks_changed.connect(bricks_changed.emit)
	tool.bricks_changed.connect(_refresh_position)
	tool.status_changed.connect(status_changed.emit)
	palette.part_chosen.connect(tool.set_part)
	palette.color_chosen.connect(tool.set_color)
	view.draw_lines(&"mirror", PackedVector3Array(), Color.CYAN)


## Places the tabs of the page on the right side.
func add_side(tabs: Control) -> void:
	_right.add_child(tabs)


## Buttons for the toolbar of the page.
func fill_toolbar(bar: Container) -> void:
	bar.add_child(BFEditorUI.button("Select", func() -> void: tool.set_mode(BFBrickTool.Mode.SELECT), "Esc. Drag to move, Alt for up and down, Shift to add"))
	bar.add_child(BFEditorUI.button("Paint", func() -> void: tool.set_mode(BFBrickTool.Mode.PAINT), "Click bricks to color them. Alt+click picks a color"))
	bar.add_child(BFEditorUI.button("✎ Draw", func() -> void: tool.set_mode(BFBrickTool.Mode.DRAW), "Paint on the surface of the bricks with a pen, bucket or eraser"))
	bar.add_child(BFEditorUI.option(["1 stud", "½ stud", "Free"], 0, func(index: int) -> void:
		tool.step = [BF.STUD, BF.STUD * 0.5, 0.01][index]
		tool.use_studs = index < 2))
	var mirror: CheckBox = CheckBox.new()
	mirror.text = "Mirror"
	mirror.tooltip_text = "Places every brick on both sides of the blue line"
	mirror.toggled.connect(func(on: bool) -> void: tool.mirror = on)
	bar.add_child(mirror)
	bar.add_child(BFEditorUI.option(["Day", "Sunset", "Night", "Interior"], 0, func(index: int) -> void:
		view.set_lighting(["day", "sunset", "night", "interior"][index])))
	var play: Button = BFEditorUI.button("Preview", Callable(), "Shows lamps and moving parts")
	play.toggle_mode = true
	play.toggled.connect(set_preview)
	bar.add_child(play)


func open(data: BFPropData) -> void:
	set_preview(false)
	prop = data
	tool.setup(prop.bricks, history, view)
	view.set_grid_visible(true)
	if prop.bricks.size() > 0:
		view.focus_on(prop.bricks.get_aabb())
	refresh_selection()
	draw_markers()


func _structure_changed() -> void:
	refresh_selection()
	draw_markers()
	if _preview != null:
		set_preview(true)
	structure_changed.emit()


func refresh_selection() -> void:
	if prop == null:
		return
	BFEditorUI.clear(selection_panel)
	_position_fields.clear()
	var count: int = tool.selection.size()
	selection_panel.add_child(BFEditorUI.label("%d brick(s) selected" % count if count > 0 else "Click a part on the left, then click in the view."))
	if count == 0:
		return
	_add_position_fields()
	var rows: Array[Array] = [
		[["Turn", func() -> void: tool.rotate_selection(Vector3.UP, PI * 0.5)], ["Tilt", func() -> void: tool.rotate_selection(Vector3.RIGHT, PI * 0.5)], ["Roll", func() -> void: tool.rotate_selection(Vector3.BACK, PI * 0.5)]],
		[["Copy", tool.copy], ["Paste", tool.paste], ["Mirror", tool.mirror_selection], ["Delete", tool.delete_selection]],
		[["Group", tool.cluster_selection.bind(true)], ["Ungroup", tool.cluster_selection.bind(false)], ["Repeat…", _on_repeat]],
	]
	rows.append_array(extra_actions)
	for row: Array in rows:
		var buttons: HFlowContainer = HFlowContainer.new()
		for entry: Array in row:
			buttons.add_child(BFEditorUI.button(str(entry[0]), entry[1] as Callable, str(entry[2]) if entry.size() > 2 else ""))
		selection_panel.add_child(buttons)
	var names: PackedStringArray = PackedStringArray(["Fixed part"])
	for group: BFPropGroup in prop.groups:
		names.append(String(group.name))
	names.append("New moving group…")
	selection_panel.add_child(BFEditorUI.heading("Moves with"))
	selection_panel.add_child(BFEditorUI.option(names, prop.bricks.groups[tool.selection[0]], func(index: int) -> void:
		if index > prop.groups.size():
			BFEditorUI.ask_text(self, "Name of the moving group", "door", add_group)
		else:
			tool.set_group_of_selection(index)))
	selection_panel.add_child(BFEditorUI.button("Add lamp here", add_light, "A light in the middle of the selected bricks"))
	selection_panel.add_child(BFEditorUI.button("Add socket here…", func() -> void: BFEditorUI.ask_text(self, "Name of the socket", "seat", add_socket), "A named place for other systems, such as seat or muzzle"))


## Exact place of the selection in meters. The arrows of the fields move by one stud or one plate.
func _add_position_fields() -> void:
	selection_panel.add_child(BFEditorUI.heading("Position"))
	var row: HBoxContainer = HBoxContainer.new()
	for axis: int in 3:
		var field: SpinBox = SpinBox.new()
		field.min_value = -500.0
		field.max_value = 500.0
		field.step = 0.001
		field.custom_arrow_step = BF.PLATE if axis == 1 else BF.STUD
		field.prefix = "XYZ"[axis]
		field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		field.tooltip_text = ["Middle, to the side", "Lowest point. 0 is the ground", "Middle, forward and back"][axis] + ". In meters: a stud is 0.4, a plate 0.16, a brick 0.48."
		_position_fields.append(field)
		row.add_child(field)
	selection_panel.add_child(row)
	_refresh_position()
	for axis: int in 3:
		_position_fields[axis].value_changed.connect(func(value: float) -> void:
			var place: Vector3 = tool.get_position()
			place[axis] = value
			tool.set_position(place))


func _refresh_position() -> void:
	if tool.selection.is_empty():
		return
	var place: Vector3 = tool.get_position()
	for axis: int in _position_fields.size():
		_position_fields[axis].set_value_no_signal(place[axis])


func _on_repeat() -> void:
	var box: AABB = tool.get_selection_aabb()
	var dialog: ConfirmationDialog = ConfirmationDialog.new()
	dialog.title = "Repeat bricks"
	var content: VBoxContainer = VBoxContainer.new()
	dialog.add_child(content)
	var values: Array[SpinBox] = []
	for entry: Array in [["Copies", 3.0], ["Studs to the right", roundf(box.size.x / BF.STUD)], ["Plates up", 0.0], ["Studs forward", 0.0]]:
		var spin: SpinBox = SpinBox.new()
		spin.min_value = -200.0
		spin.max_value = 200.0
		spin.value = entry[1]
		values.append(spin)
		content.add_child(BFEditorUI.row([BFEditorUI.label(str(entry[0])), spin]))
	dialog.confirmed.connect(func() -> void:
		tool.repeat_selection(Vector3(values[1].value * BF.STUD, values[2].value * BF.PLATE, -values[3].value * BF.STUD), clampi(int(values[0].value), 1, 200)))
	BFEditorUI.add_dialog(self, dialog)
	dialog.popup_centered()


## Makes a moving group from the selection. The pivot starts in the middle. [param values] sets more properties.
func add_group(group_name: String, values: Dictionary = {}) -> void:
	var group: BFPropGroup = BFPropGroup.new()
	group.name = StringName(BFEditorUI.to_id(group_name))
	group.pivot = tool.get_selection_aabb().get_center()
	for key: StringName in values:
		group.set(key, values[key])
	var list: Array[BFPropGroup] = prop.groups.duplicate()
	list.append(group)
	history.set_value("Add moving group", prop, &"groups", list, _structure_changed)
	tool.set_group_of_selection(list.size())
	_structure_changed()


func add_light() -> void:
	var light: BFPropLight = BFPropLight.new()
	light.position = tool.get_selection_aabb().get_center()
	light.color = BFBrickColors.get_color(prop.bricks.colors[tool.selection[0]])
	light.color.a = 1.0
	var group: int = prop.bricks.groups[tool.selection[0]]
	if group > 0:
		light.glow_group = prop.groups[group - 1].name
	var list: Array[BFPropLight] = prop.lights.duplicate()
	list.append(light)
	history.set_value("Add lamp", prop, &"lights", list, _structure_changed)


func add_socket(socket_name: String) -> void:
	set_socket(StringName(BFEditorUI.to_id(socket_name)), tool.get_selection_aabb().get_center())


func set_socket(socket: StringName, place: Vector3) -> void:
	var list: Dictionary[StringName, Transform3D] = prop.sockets.duplicate()
	list[socket] = Transform3D(Basis.IDENTITY, place)
	history.set_value("Add socket", prop, &"sockets", list, _structure_changed)


func draw_markers() -> void:
	var boxes: Array[Array] = []
	for light: BFPropLight in prop.lights:
		boxes.append([Transform3D(Basis.IDENTITY, light.position), AABB(Vector3.ONE * -0.08, Vector3.ONE * 0.16)])
	view.draw_boxes(&"lights", boxes, Color.YELLOW)
	var sockets: Array[Array] = []
	for socket: StringName in prop.sockets:
		sockets.append([prop.sockets[socket], AABB(Vector3.ONE * -0.08, Vector3.ONE * 0.16)])
	view.draw_boxes(&"sockets", sockets, Color.CYAN)


## Shows the model as it looks after a step.
func show_step(step: int) -> void:
	tool.brick_view.limit = -1 if step >= prop.get_step_count() else (0 if step == 0 else prop.get_step_end(step - 1))
	tool.brick_view.refresh()


func set_preview(on: bool) -> void:
	if _preview != null:
		_preview.queue_free()
		_preview = null
	if tool.brick_view == null:
		return
	tool.brick_view.visible = not on
	if on:
		BFPropVisual.forget(prop)
		_preview = BFPropVisual.create(prop)
		view.root.add_child(_preview)
		_preview.move_all(true)
