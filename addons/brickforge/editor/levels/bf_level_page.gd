@tool
class_name BFLevelPage
extends VBoxContainer
## The Level Editor: bricks, scenery, gameplay objects, objectives, cast, checks and play-tests.

signal prop_edit_requested(path: String)
signal logic_requested(level: BFLevelData, title: String)

enum Mode { OBJECTS, BRICKS, SCENERY }

const HEAT_CELL: float = 4.0

var undo_redo: EditorUndoRedoManager
## "levels", or "worlds" in the World Editor.
var category: StringName = &"levels"
var noun: String = "level"
var history: BFEditHistory
var definition: BFLevelDef
var level: BFLevelData
var section: int = 0
var mode: Mode = Mode.OBJECTS
var view: BFEditor3DView
var objects: BFObjectTool
var bricks: BFBrickTool
var terrain: BFTerrainTool
var report: BFSolver.Report

var _title: Label
var _section_menu: OptionButton
var _palettes: Dictionary[Mode, Control] = {}
var _mode_buttons: Dictionary[Mode, Button] = {}
var _object_palette: BFObjectPalette
var _part_palette: BFPartPalette
var _inspector: VBoxContainer
var _level_panel: VBoxContainer
var _objectives_panel: BFPropertyPanel
var _cast_panel: VBoxContainer
var _check_panel: VBoxContainer
var _scenery_panel: VBoxContainer
var _status: Label
var _heat: Node3D
## Tools for painting on bricks.
var _paint_holder: VBoxContainer
var _suggest: BFSuggest = BFSuggest.new()
## Camera of every section: path -> [pivot, yaw, pitch, distance].
var _cameras: Dictionary[String, Array] = {}
var _test_options: Dictionary = {"free_play": false, "god": false, "overlay": false}
var _test_cast: Array[StringName] = []
var _is_refreshing: bool = false


func _ready() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	history = BFEditHistory.new(undo_redo)
	_build_toolbar()
	var split: HSplitContainer = HSplitContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(split)
	split.add_child(_build_palettes())
	var right: HSplitContainer = HSplitContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.add_child(right)
	view = BFEditor3DView.new()
	view.size_flags_stretch_ratio = 3.0
	right.add_child(view)
	right.add_child(_build_tabs())
	_status = BFEditorUI.label("", true)
	_status.clip_text = true
	add_child(_status)
	objects = BFObjectTool.new()
	add_child(objects)
	bricks = BFBrickTool.new()
	bricks.mode = BFBrickTool.Mode.PLACE
	add_child(bricks)
	_paint_holder.visible = false
	_paint_holder.add_child(BFPaintBar.new(bricks.brush))
	bricks.mode_changed.connect(func() -> void: _paint_holder.visible = bricks.mode == BFBrickTool.Mode.DRAW)
	terrain = BFTerrainTool.new()
	add_child(terrain)
	_part_palette.part_chosen.connect(bricks.set_part)
	_part_palette.color_chosen.connect(bricks.set_color)
	objects.selection_changed.connect(_refresh_inspector)
	objects.objects_changed.connect(_refresh_status)
	objects.status_changed.connect(func(text: String) -> void: _status.text = text)
	bricks.bricks_changed.connect(_refresh_status)
	view.tool_input.connect(_on_view_input)
	var ids: Array[StringName] = BF.api.content.get_ids(category)
	if ids.is_empty():
		_open_empty()
	else:
		open_level(BF.api.content.get_item(category, ids[0]) as BFLevelDef)


# --- Layout ------------------------------------------------------------------------------------

func _build_toolbar() -> void:
	var bar: HFlowContainer = HFlowContainer.new()
	add_child(bar)
	_title = BFEditorUI.heading("Level")
	_title.custom_minimum_size.x = 150.0 * BFEditorUI.scale()
	bar.add_child(_title)
	bar.add_child(BFEditorUI.button("New…", func() -> void: BFEditorUI.ask_text(self, "Name of the %s" % noun, "", create_level)))
	bar.add_child(BFEditorUI.button("Open", _show_open_menu))
	_section_menu = BFEditorUI.option([], -1, _on_section_chosen)
	_section_menu.tooltip_text = "Sections are played one after another, with a loading screen between them"
	bar.add_child(_section_menu)
	bar.add_child(BFEditorUI.button("Save", save))
	bar.add_child(VSeparator.new())
	var group: ButtonGroup = ButtonGroup.new()
	for entry: Array in [["Objects", Mode.OBJECTS, "Gameplay objects and props"], ["Bricks", Mode.BRICKS, "Build with single bricks"], ["Scenery", Mode.SCENERY, "Terrain, light and models"]]:
		var button: Button = BFEditorUI.button(str(entry[0]), Callable(), str(entry[2]))
		button.toggle_mode = true
		button.button_group = group
		button.pressed.connect(set_mode.bind(entry[1]))
		bar.add_child(button)
		_mode_buttons[entry[1] as Mode] = button
	bar.add_child(BFEditorUI.option(["1 stud", "½ stud", "Free"], 0, func(index: int) -> void:
		objects.step = [BF.STUD, BF.STUD * 0.5, 0.05][index]
		bricks.step = [BF.STUD, BF.STUD * 0.5, 0.01][index]
		bricks.use_studs = index < 2))
	bar.add_child(VSeparator.new())
	var heat: Button = BFEditorUI.button("Stud map", Callable(), "Colors show how many studs lie in every part of the level")
	heat.toggle_mode = true
	heat.toggled.connect(show_heat_map)
	bar.add_child(heat)
	bar.add_child(BFEditorUI.button("Logic", func() -> void: logic_requested.emit(level, definition.display_name), "Open the logic of this section"))
	bar.add_child(BFEditorUI.button("▶ Play", play.bind(false), "Test this section from the start"))
	bar.add_child(BFEditorUI.button("▶ From here", play.bind(true), "Test from the middle of the view"))
	var options: MenuButton = MenuButton.new()
	options.text = "Test options ▾"
	var popup: PopupMenu = options.get_popup()
	popup.hide_on_checkable_item_selection = false
	var keys: Array[String] = ["free_play", "god", "overlay"]
	for text: String in ["Free Play", "No damage", "Show names and areas"]:
		popup.add_check_item(text)
	popup.index_pressed.connect(func(index: int) -> void:
		_test_options[keys[index]] = not _test_options[keys[index]]
		popup.set_item_checked(index, _test_options[keys[index]] as bool))
	bar.add_child(options)


func _build_palettes() -> Control:
	var box: MarginContainer = MarginContainer.new()
	_object_palette = BFObjectPalette.new()
	_object_palette.type_chosen.connect(place_type)
	_object_palette.prop_chosen.connect(place_prop)
	_object_palette.prop_edit_requested.connect(func(path: String) -> void: prop_edit_requested.emit(path))
	_part_palette = BFPartPalette.new()
	_scenery_panel = VBoxContainer.new()
	_scenery_panel.custom_minimum_size.x = 240.0 * BFEditorUI.scale()
	var brick_box: VBoxContainer = VBoxContainer.new()
	brick_box.add_child(BFEditorUI.row([
		BFEditorUI.button("Select", func() -> void: bricks.set_mode(BFBrickTool.Mode.SELECT), "Esc"),
		BFEditorUI.button("Paint", func() -> void: bricks.set_mode(BFBrickTool.Mode.PAINT)),
		BFEditorUI.button("✎ Draw", func() -> void: bricks.set_mode(BFBrickTool.Mode.DRAW), "Paint on the surface of the bricks"),
		BFEditorUI.button("Fill…", _ask_fill, "Fill an area with bricks"),
		BFEditorUI.button("Make prop…", func() -> void: BFEditorUI.ask_text(self, "Name of the prop", "", make_prop), "Turn the selected bricks into a prop"),
	]))
	_paint_holder = VBoxContainer.new()
	brick_box.add_child(_paint_holder)
	_part_palette.size_flags_vertical = Control.SIZE_EXPAND_FILL
	brick_box.add_child(_part_palette)
	_palettes = {Mode.OBJECTS: _object_palette, Mode.BRICKS: brick_box, Mode.SCENERY: BFEditorUI.scroll(_scenery_panel)}
	for palette: Control in _palettes.values():
		box.add_child(palette)
	return box


func _build_tabs() -> TabContainer:
	var tabs: TabContainer = TabContainer.new()
	tabs.custom_minimum_size.x = 330.0 * BFEditorUI.scale()
	_inspector = VBoxContainer.new()
	_level_panel = VBoxContainer.new()
	_objectives_panel = _make_panel()
	_objectives_panel.suggest = _suggest_objective
	_objectives_panel.value_changed.connect(_set_level_value)
	_cast_panel = VBoxContainer.new()
	_check_panel = VBoxContainer.new()
	for entry: Array in [["Object", _inspector], ["Level", _level_panel], ["Objectives", _objectives_panel], ["Cast", _cast_panel], ["Check", _check_panel]]:
		var scroll: ScrollContainer = BFEditorUI.scroll(entry[1] as Control)
		scroll.name = str(entry[0])
		tabs.add_child(scroll)
	return tabs


func _make_panel() -> BFPropertyPanel:
	var panel: BFPropertyPanel = BFPropertyPanel.new()
	panel.suggest = _suggest.get_options
	return panel


func _suggest_objective(field: StringName) -> PackedStringArray:
	if field == &"kind":
		return PackedStringArray(BF.api.registry.get_ids(&"objectives"))
	if field == &"event":
		return PackedStringArray(["activated", "destroyed", "built", "collected", "entered", "opened"])
	return _suggest.get_options(field)


# --- Files -------------------------------------------------------------------------------------

func _open_empty() -> void:
	var empty: BFLevelDef = _make_definition()
	empty.display_name = "Untitled"
	_show(empty, _make_first_section(), 0)


## A new section is playable at once.
static func make_starter_section() -> BFLevelData:
	var data: BFLevelData = BFLevelData.new()
	data.add(&"core.block", "ground", Vector3(0.0, -BF.BRICK, 0.0), {&"size": Vector3(24.0, BF.BRICK, 24.0), &"color": Color("4b9f4a")})
	data.add(&"core.start", "start", Vector3(0.0, 0.0, 9.6))
	data.add(&"core.level_end", "level_end", Vector3(0.0, 0.0, -9.6))
	return data


func _make_first_section() -> BFLevelData:
	return make_starter_section()


func create_level(display_name: String) -> void:
	var id: String = BFEditorUI.to_id(display_name)
	if id.is_empty():
		return
	if BF.api.content.has_item(category, StringName(id)):
		BFEditorUI.message(self, "New level", "A level with this name already exists.")
		return
	var created: BFLevelDef = _make_definition()
	created.id = StringName(id)
	created.display_name = display_name
	created.story_cast = BFProgress.list_ids(&"characters").slice(0, 2)
	var data: BFLevelData = _make_first_section()
	data.id = StringName(id + "_a")
	created.sections = [_get_section_path(created, 0)]
	BFEditorUI.save_resource(data, created.sections[0])
	BFEditorUI.save_resource(created, _get_path(created))
	BF.api.content.add(category, created)
	open_level(created)


func _get_folder() -> String:
	return BF.api.config.content_root.path_join(BFContent.FOLDERS[category])


func _make_definition() -> BFLevelDef:
	return BFLevelDef.new()


func _get_path(def: BFLevelDef) -> String:
	return def.resource_path if not def.resource_path.is_empty() else "%s/%s/%s.tres" % [_get_folder(), def.id, def.id]


func _get_section_path(def: BFLevelDef, index: int) -> String:
	return "%s/%s/section_%s.tres" % [_get_folder(), def.id, char(97 + index)]


func _show_open_menu() -> void:
	var menu: PopupMenu = PopupMenu.new()
	var ids: Array[StringName] = BF.api.content.get_ids(category)
	for id: StringName in ids:
		menu.add_item((BF.api.content.get_item(category, id) as BFLevelDef).display_name)
	menu.index_pressed.connect(func(index: int) -> void: open_level(BF.api.content.get_item(category, ids[index]) as BFLevelDef))
	BFEditorUI.add_dialog(self, menu)
	menu.position = Vector2i(get_screen_position() + get_local_mouse_position())
	menu.popup()


func open_level(def: BFLevelDef, index: int = 0) -> void:
	var data: BFLevelData = def.load_section(index)
	if data == null:
		BFEditorUI.message(self, "Open level", "Section %d of '%s' could not be loaded." % [index + 1, def.display_name])
		return
	_show(def, data, index)


func _show(def: BFLevelDef, data: BFLevelData, index: int) -> void:
	_remember_camera()
	definition = def
	level = data
	section = index
	report = null
	history.context = level
	_suggest.level = level
	objects.setup(level, history, view, null)
	bricks.setup(level.bricks, history, view)
	objects.picker = bricks.picker
	if terrain.objects == null:
		terrain.setup(objects)
	view.set_lighting(level.environment, level.fog_density)
	view.set_grid_visible(true)
	var stored: Array = _cameras.get(level.resource_path, [])
	if stored.is_empty():
		var start: BFObjectData = level.find("start")
		view.pivot = start.transform.origin if start != null else Vector3.ZERO
		view.distance = 18.0
	else:
		view.pivot = stored[0]
		view.yaw = stored[1]
		view.pitch = stored[2]
		view.distance = stored[3]
	view.update_camera()
	set_mode(mode)
	refresh()


func _remember_camera() -> void:
	if level != null:
		_cameras[level.resource_path] = [view.pivot, view.yaw, view.pitch, view.distance]


func save() -> void:
	if definition.id.is_empty():
		BFEditorUI.ask_text(self, "Name of the %s" % noun, "", func(text: String) -> void:
			var data: BFLevelData = level
			var id: String = BFEditorUI.to_id(text)
			if id.is_empty() or BF.api.content.has_item(category, StringName(id)):
				BFEditorUI.message(self, "Save", "Choose another name.")
				return
			definition.id = StringName(id)
			definition.display_name = text
			data.id = StringName(id + "_a")
			definition.sections = [_get_section_path(definition, 0)]
			BF.api.content.add(category, definition)
			save())
		return
	definition.collectible_totals = count_collectibles()
	if BFEditorUI.save_resource(level, definition.sections[section]) == OK and BFEditorUI.save_resource(definition, _get_path(definition)) == OK:
		_status.text = "Saved %s" % definition.display_name
		_title.text = definition.display_name


func _on_section_chosen(index: int) -> void:
	if index < definition.sections.size():
		save()
		open_level(definition, index)
	else:
		add_section()


func add_section() -> void:
	if definition.id.is_empty():
		save()
		return
	save()
	var index: int = definition.sections.size()
	var data: BFLevelData = make_starter_section()
	data.id = StringName("%s_%s" % [definition.id, char(97 + index)])
	data.environment = level.environment
	data.music = level.music
	var path: String = _get_section_path(definition, index)
	if BFEditorUI.save_resource(data, path) != OK:
		return
	var list: PackedStringArray = definition.sections.duplicate()
	list.append(path)
	definition.sections = list
	BFEditorUI.save_resource(definition, _get_path(definition))
	open_level(definition, index)


# --- Modes and placing -------------------------------------------------------------------------

func set_mode(new_mode: Mode) -> void:
	mode = new_mode
	for entry: Mode in _palettes:
		_palettes[entry].visible = entry == mode
		_mode_buttons[entry].set_pressed_no_signal(entry == mode)
	objects.set_active(mode == Mode.OBJECTS)
	bricks.set_active(mode == Mode.BRICKS)
	terrain.is_active = mode == Mode.SCENERY


func place_type(type: BFObjectType) -> void:
	set_mode(Mode.OBJECTS)
	objects.start_placing(BFLevelPlacer.make_object(type, level, view.pivot))


func place_prop(prop: BFPropData) -> void:
	set_mode(Mode.OBJECTS)
	objects.start_placing(BFLevelPlacer.make_prop_object(prop, level, view.pivot))


## Props changed in the Prop Creator look new at once.
func on_prop_saved(_prop: BFPropData) -> void:
	_object_palette.refresh()
	if level != null:
		objects.rebuild()


func _on_view_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and not event.is_pressed() and _object_palette != null:
		_object_palette.clear_choice.call_deferred()


func _ask_fill() -> void:
	var dialog: ConfirmationDialog = ConfirmationDialog.new()
	dialog.title = "Fill an area with bricks"
	var box: VBoxContainer = VBoxContainer.new()
	dialog.add_child(box)
	var spins: Array[SpinBox] = []
	for entry: Array in [["Width in studs", 8], ["Height in plates", 3], ["Depth in studs", 8]]:
		var spin: SpinBox = SpinBox.new()
		spin.min_value = 1
		spin.max_value = 128
		spin.value = entry[1]
		spins.append(spin)
		box.add_child(BFEditorUI.row([BFEditorUI.label(str(entry[0])), spin]))
	dialog.confirmed.connect(func() -> void:
		var size: Vector3 = Vector3(spins[0].value * BF.STUD, spins[1].value * BF.PLATE, spins[2].value * BF.STUD)
		var corner: Vector3 = (view.pivot - Vector3(size.x, 0.0, size.z) * 0.5).snapped(Vector3(BF.STUD, BF.PLATE, BF.STUD))
		corner.y = maxf(corner.y, 0.0)
		bricks.fill(AABB(corner, size), BFBrickColors.get_color(bricks.color)))
	BFEditorUI.add_dialog(self, dialog)
	dialog.popup_centered()


## Selected bricks become a prop, and the prop takes their place.
func make_prop(display_name: String) -> void:
	var id: String = BFEditorUI.to_id(display_name)
	if id.is_empty() or bricks.selection.is_empty():
		BFEditorUI.message(self, "Make a prop", "Select some bricks first.")
		return
	if BF.api.content.has_item(&"props", StringName(id)):
		BFEditorUI.message(self, "Make a prop", "A prop with this name already exists.")
		return
	var box: AABB = bricks.get_selection_aabb()
	var center: Vector3 = Vector3(box.get_center().x, box.position.y, box.get_center().z).snapped(Vector3(BF.STUD * 0.5, 0.001, BF.STUD * 0.5))
	var prop: BFPropData = BFPropData.new()
	prop.id = StringName(id)
	prop.display_name = display_name
	for index: int in bricks.selection:
		var place: Transform3D = level.bricks.get_transform(index)
		place.origin -= center
		prop.bricks.add(level.bricks.get_part_id(index), level.bricks.colors[index], place)
	if BFEditorUI.save_resource(prop, "%s/%s.tres" % [BFPropPage.FOLDER, id]) != OK:
		return
	BF.api.content.add(&"props", prop)
	BFPropThumbnail.render(prop, self)
	bricks.delete_selection()
	objects.add([BFLevelPlacer.make_prop_object(prop, level, center)] as Array[BFObjectData], "Place prop")
	_object_palette.refresh()


# --- Panels ------------------------------------------------------------------------------------

func refresh() -> void:
	_title.text = definition.display_name
	_section_menu.clear()
	for index: int in maxi(definition.sections.size(), 1):
		_section_menu.add_item("Section %s" % char(65 + index))
	_section_menu.add_item("Add section…")
	_section_menu.select(section)
	_refresh_panels()
	_refresh_inspector()
	_refresh_status()
	_refresh_check()


func _refresh_panels() -> void:
	BFEditorUI.clear(_level_panel)
	_level_panel.add_child(BFEditorUI.heading(noun.capitalize()))
	_add_panel(_level_panel, definition, [&"id", &"sections", &"story_cast", &"has_free_play"] as Array[StringName])
	_level_panel.add_child(BFEditorUI.heading("This section"))
	_add_panel(_level_panel, level, _hide_all_but(level, [&"kill_height", &"camera_offset", &"music"] as Array[StringName]))
	_objectives_panel.show_object(level, _hide_all_but(level, [&"objectives"] as Array[StringName]))
	BFEditorUI.clear(_cast_panel)
	_cast_panel.add_child(BFEditorUI.heading("Story"))
	_add_panel(_cast_panel, definition, _hide_all_but(definition, [&"story_cast", &"has_free_play"] as Array[StringName]))
	_cast_panel.add_child(BFEditorUI.label("Other cast in this section only:", true))
	_add_panel(_cast_panel, level, _hide_all_but(level, [&"cast"] as Array[StringName]))
	_cast_panel.add_child(BFEditorUI.heading("Play-test with"))
	for id: StringName in BF.api.content.get_ids(&"characters"):
		var check: CheckBox = CheckBox.new()
		check.text = (BF.api.content.get_item(&"characters", id) as BFCharacterDef).display_name
		check.button_pressed = id in _test_cast
		check.toggled.connect(func(on: bool) -> void:
			_test_cast.erase(id)
			if on:
				_test_cast.append(id))
		_cast_panel.add_child(check)
	_cast_panel.add_child(BFEditorUI.label("Nothing chosen: the normal cast plays.", true))
	_refresh_scenery()


func _add_panel(parent: Node, object: Resource, hidden: Array[StringName]) -> void:
	var panel: BFPropertyPanel = _make_panel()
	parent.add_child(panel)
	panel.show_object(object, hidden)
	panel.value_changed.connect(func(property: StringName, value: Variant) -> void:
		history.set_value("Change %s" % String(property).capitalize(), object, property, value, _queue_refresh))


static func _hide_all_but(object: Object, shown: Array[StringName]) -> Array[StringName]:
	var result: Array[StringName] = []
	for property: Dictionary in BFPropertyPanel.list_properties(object):
		var id: StringName = StringName(str(property["name"]))
		if id not in shown:
			result.append(id)
	return result


func _set_level_value(property: StringName, value: Variant) -> void:
	history.set_value("Change %s" % String(property).capitalize(), level, property, value, _queue_refresh)


## Fields must not disappear while they still handle their own click.
func _queue_refresh() -> void:
	if _is_refreshing:
		return
	_is_refreshing = true
	_do_refresh.call_deferred()


func _do_refresh() -> void:
	_is_refreshing = false
	view.set_lighting(level.environment, level.fog_density)
	_title.text = definition.display_name
	_refresh_panels()
	_refresh_status()


func _refresh_scenery() -> void:
	BFEditorUI.clear(_scenery_panel)
	_scenery_panel.add_child(BFEditorUI.heading("Light and sky"))
	_add_panel(_scenery_panel, level, _hide_all_but(level, [&"environment", &"fog_density"] as Array[StringName]))
	_scenery_panel.add_child(BFEditorUI.heading("Terrain"))
	if terrain.objects == null or terrain.find_terrain() == null:
		_scenery_panel.add_child(BFEditorUI.button("Create terrain", func() -> void:
			terrain.create_terrain(32, 32)
			_queue_refresh()))
	else:
		_scenery_panel.add_child(BFEditorUI.option(["Raise", "Lower", "Flatten", "Smooth"], terrain.brush, func(index: int) -> void: terrain.brush = index as BFTerrainTool.Brush))
		var size: HSlider = HSlider.new()
		size.min_value = 0
		size.max_value = 8
		size.value = terrain.radius
		size.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size.value_changed.connect(func(value: float) -> void: terrain.radius = int(value))
		_scenery_panel.add_child(BFEditorUI.row([BFEditorUI.label("Brush size"), size]))
		_scenery_panel.add_child(BFEditorUI.label("Drag in the view to paint.", true))
	_scenery_panel.add_child(BFEditorUI.heading("Models"))
	_scenery_panel.add_child(BFEditorUI.button("Place a model…", func() -> void:
		BFEditorUI.ask_file(self, ["*.glb,*.gltf,*.tscn ; Models and scenes"], false, place_model)))


func place_model(path: String) -> void:
	set_mode(Mode.OBJECTS)
	var object: BFObjectData = BFLevelPlacer.make_object(BF.api.objects.get_type(&"core.scene"), level, view.pivot)
	object.name = level.make_name(path.get_file().get_basename())
	object.properties[&"scene"] = path
	objects.start_placing(object)


func _refresh_inspector() -> void:
	if _inspector == null or level == null:
		return
	# The click that changed the selection may come from a field of this panel.
	BFEditorUI.clear(_inspector)
	var selected: Array[BFObjectData] = objects.selection
	if selected.is_empty():
		_inspector.add_child(BFEditorUI.label("Choose something on the left and click in the view.\nClick an object to change it.", true))
		return
	_inspector.add_child(BFEditorUI.row([
		BFEditorUI.button("Turn", objects.rotate_selection.bind(90.0), "R"), BFEditorUI.button("Duplicate", objects.duplicate_selection, "Ctrl+D"),
		BFEditorUI.button("Delete", objects.delete_selection, "Del")]))
	if selected.size() > 1:
		_inspector.add_child(BFEditorUI.label("%d objects selected" % selected.size()))
		if selected.any(func(object: BFObjectData) -> bool: return object.type != selected[0].type):
			return
	var object: BFObjectData = selected[0]
	var type: BFObjectType = BF.api.objects.get_type(object.type)
	_inspector.add_child(BFEditorUI.heading(type.display_name if type != null else String(object.type)))
	if type == null:
		_inspector.add_child(BFEditorUI.label("The module of this object is switched off or missing."))
		return
	if selected.size() == 1:
		_add_place_fields(object)
	var properties: Array[Dictionary] = type.get_properties()
	var extra: Array[Array] = BF.api.objects.get_extra_properties(type.source)
	for entry: Array in extra:
		properties.append({"name": String(entry[0] as StringName), "type": typeof(entry[1]), "usage": PROPERTY_USAGE_DEFAULT, "hint": 0, "hint_string": ""})
	var panel: BFPropertyPanel = _make_panel()
	_inspector.add_child(panel)
	panel.show_properties(properties, func(property: StringName) -> Variant:
		if object.properties.has(property):
			return object.properties[property]
		for entry: Array in extra:
			if entry[0] == property:
				return entry[1]
		return type.get_default(property), [] as Array[StringName], BFPropertyPanel.get_docs(type.source))
	panel.value_changed.connect(func(property: StringName, value: Variant) -> void:
		objects.set_property.call_deferred(selected.duplicate(), property, value))
	var prop_path: String = str(object.properties.get(&"prop", ""))
	if not prop_path.is_empty():
		_inspector.add_child(BFEditorUI.button("Edit in Prop Creator", func() -> void: prop_edit_requested.emit(prop_path)))


func _add_place_fields(object: BFObjectData) -> void:
	var panel: BFPropertyPanel = BFPropertyPanel.new()
	_inspector.add_child(panel)
	var fields: Array[Dictionary] = [
		{"name": "name", "type": TYPE_STRING, "usage": PROPERTY_USAGE_DEFAULT},
		{"name": "position", "type": TYPE_VECTOR3, "usage": PROPERTY_USAGE_DEFAULT},
		{"name": "turned", "type": TYPE_FLOAT, "usage": PROPERTY_USAGE_DEFAULT},
	]
	panel.show_properties(fields, _read_place.bind(object))
	panel.value_changed.connect(func(property: StringName, value: Variant) -> void: _write_place.call_deferred(object, property, value))


func _read_place(property: StringName, object: BFObjectData) -> Variant:
	if property == &"name":
		return object.name
	if property == &"position":
		return object.transform.origin.snapped(Vector3.ONE * 0.001)
	return snappedf(rad_to_deg(object.transform.basis.get_euler().y), 0.01)


func _write_place(object: BFObjectData, property: StringName, value: Variant) -> void:
	if property == &"name":
		objects.rename(object, str(value))
		return
	var place: Transform3D = Transform3D(object.transform.basis, value as Vector3) if property == &"position" else Transform3D(Basis(Vector3.UP, deg_to_rad(value as float)), object.transform.origin)
	objects.set_transforms([object] as Array[BFObjectData], [place] as Array[Transform3D])


## Collectible type -> number placed in all sections.
func count_collectibles() -> Dictionary[StringName, int]:
	var result: Dictionary[StringName, int] = {}
	for index: int in maxi(definition.sections.size(), 1):
		var data: BFLevelData = level if index == section else definition.load_section(index)
		if data == null:
			continue
		for object: BFObjectData in data.objects:
			var type: BFObjectType = BF.api.objects.get_type(object.type)
			if type == null:
				continue
			var kind: StringName = &""
			if type.source == BFCollectible:
				kind = object.properties.get(&"type_id", type.get_default(&"type_id"))
			elif type.source == BFPeril:
				kind = &"core.peril"
			else:
				kind = StringName(str(object.properties.get(&"contains", "")))
			if not kind.is_empty():
				result[kind] = result.get(kind, 0) + 1
	return result


func _refresh_status() -> void:
	if definition == null:
		return
	var parts: PackedStringArray = PackedStringArray(["%d objects" % level.objects.size(), "%d bricks" % level.bricks.size()])
	var counts: Dictionary[StringName, int] = count_collectibles()
	if definition.minikit_total > 0 and not counts.has(&"core.minikit"):
		counts[&"core.minikit"] = 0
	for id: StringName in counts:
		var type: BFCollectibleType = BF.api.content.get_item(&"collectible_types", id) as BFCollectibleType
		var title: String = type.plural_name if type != null else String(id)
		parts.append("%s %d%s" % [title, counts[id], "/%d placed" % definition.minikit_total if id == &"core.minikit" else ""])
	_status.text = " · ".join(parts) + "    Shift+click places more · R turns · Alt+drag lifts · F focus"
	if _heat != null:
		show_heat_map(true)


## Studs of every object by its place.
func get_stud_cells() -> Dictionary[Vector2i, int]:
	var result: Dictionary[Vector2i, int] = {}
	for object: BFObjectData in level.objects:
		var node: BFLevelObject = objects.get_node_of(object)
		if node == null:
			continue
		var info: BFSolveInfo = BFSolveInfo.new()
		node.describe_for_solver(info)
		if info.studs > 0:
			var cell: Vector2i = Vector2i(floori(object.transform.origin.x / HEAT_CELL), floori(object.transform.origin.z / HEAT_CELL))
			result[cell] = result.get(cell, 0) + info.studs
	return result


func show_heat_map(shown: bool) -> void:
	if _heat != null:
		_heat.queue_free()
		_heat = null
	if not shown:
		return
	_heat = Node3D.new()
	view.root.add_child(_heat)
	var cells: Dictionary[Vector2i, int] = get_stud_cells()
	var most: int = 1
	for value: int in cells.values():
		most = maxi(most, value)
	for cell: Vector2i in cells:
		var share: float = float(cells[cell]) / most
		var box: BoxMesh = BoxMesh.new()
		box.size = Vector3(HEAT_CELL * 0.94, 0.05, HEAT_CELL * 0.94)
		var tint: Color = Color(0.15, 0.4, 1.0).lerp(Color(1.0, 0.25, 0.05), share)
		tint.a = 0.45
		var place: Vector3 = Vector3((cell.x + 0.5) * HEAT_CELL, 0.2, (cell.y + 0.5) * HEAT_CELL)
		_heat.add_child(BFShape.mesh(box, tint, place))
		var label: Label3D = BFShape.label(BFBinding.group_digits(cells[cell]), 0.6)
		label.position += place
		label.no_depth_test = true
		_heat.add_child(label)


# --- Check and play ----------------------------------------------------------------------------

func check() -> BFSolver.Report:
	var solver: BFSolver = BFSolver.new(level, view.viewport)
	if BFEditorHost.instance != null:
		for extension: BFEditorExtension in BFEditorHost.instance.extensions:
			solver.rules.append_array(extension.solver_rules)
	report = solver.check(definition)
	_refresh_check()
	return report


func _refresh_check() -> void:
	BFEditorUI.clear(_check_panel)
	_check_panel.add_child(BFEditorUI.button("Check this section", func() -> void: check.call_deferred(), "Finds out what players can reach with which abilities"))
	if report == null:
		_check_panel.add_child(BFEditorUI.label("Checks whether the story can be finished\nand which abilities every collectible needs.", true))
		return
	_check_panel.add_child(BFEditorUI.heading("✔ The story can be finished" if report.can_finish else "✘ The story cast cannot finish this section"))
	var target: int = definition.stud_target
	var sections: int = maxi(definition.sections.size(), 1)
	_check_panel.add_child(BFEditorUI.label("Studs for the story cast: %s\nWith all characters: %s\nTarget of the level: %s%s" % [
		BFBinding.group_digits(report.studs_story), BFBinding.group_digits(report.studs_all), BFBinding.group_digits(target),
		"" if report.studs_all * sections >= target else "\n✘ Not enough studs for the target"]))
	_add_names("In Story Mode", report.story)
	_check_panel.add_child(BFEditorUI.heading("Needs an ability"))
	for name: String in report.needs:
		_add_name(name, "%s: %s" % [name, ", ".join(report.needs[name])])
	_add_names("✘ Unreachable, even with all characters", report.unreachable)
	_add_names("Not used in Story Mode", report.unused)
	if not report.warnings.is_empty():
		_check_panel.add_child(BFEditorUI.heading("Please look at"))
	for warning: String in report.warnings:
		var label: Label = BFEditorUI.label(warning)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_check_panel.add_child(label)


func _add_names(title: String, names: Array[String]) -> void:
	if names.is_empty():
		return
	_check_panel.add_child(BFEditorUI.heading(title))
	for name: String in names:
		_add_name(name, name)


func _add_name(name: String, text: String) -> void:
	var button: Button = BFEditorUI.button(text, show_object.bind(name))
	button.flat = true
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_check_panel.add_child(button)


func show_object(name: String) -> void:
	var object: BFObjectData = level.find(name)
	if object != null:
		set_mode(Mode.OBJECTS)
		objects.select([object] as Array[BFObjectData])
		objects.focus()


## Options for a play-test of the current section.
func get_play_options(from_view: bool) -> Dictionary:
	var options: Dictionary = _test_options.duplicate()
	options["level"] = String(definition.id)
	options["category"] = String(category)
	options["section"] = section
	options["cast"] = Array(PackedStringArray(_test_cast))
	if from_view:
		var place: Vector3 = objects.find_place(view.size * 0.5)
		options["start"] = [place.x, place.y + 0.1, place.z]
	return options


func play(from_view: bool) -> void:
	_remember_camera()
	if definition.id.is_empty():
		BFEditorUI.message(self, "Play", "Save the level first.")
		return
	# The game reads its content from files.
	BFEditorUI.save_resource(definition, _get_path(definition))
	var result: Error = BFPlaytest.prepare(level, get_play_options(from_view))
	if result != OK:
		BFEditorUI.message(self, "Play", "The test could not be prepared: %s" % error_string(result))
		return
	if Engine.is_editor_hint():
		EditorInterface.play_custom_scene(BFPlaytest.SCENE)
