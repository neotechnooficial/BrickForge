@tool
class_name BFPropPage
extends VBoxContainer
## The Prop Creator: build a prop from bricks, decide what it does, and save it.

signal saved(prop: BFPropData)

const FOLDER: String = "res://game/props"
## Object types a prop can become, with the names shown to the user.
const PURPOSES: Array[Array] = [
	["Scenery", &"core.prop"], ["Breakable object", &"core.destructible"], ["Build pile", &"core.build_pile"], ["Switch", &"core.repair_spot"],
	["Push block", &"core.push_block"], ["Carried item", &"core.carry_item"], ["Lift object", &"core.lift_object"], ["Lever", &"core.lever"], ["Terminal", &"core.terminal"],
]

var undo_redo: EditorUndoRedoManager
var history: BFEditHistory
var prop: BFPropData
var path: String = ""
var workshop: BFBrickWorkshop
var tool: BFBrickTool:
	get:
		return workshop.tool
var view: BFEditor3DView:
	get:
		return workshop.view

var _palette: BFPartPalette:
	get:
		return workshop.palette
var _title: Label
var _status: Label
var _groups_panel: BFPropertyPanel
var _behavior_panel: VBoxContainer
var _steps_panel: VBoxContainer
var _suggest: BFSuggest = BFSuggest.new()
var _saved_state: int = 0


func _ready() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	history = BFEditHistory.new(undo_redo)
	workshop = BFBrickWorkshop.new(history)
	_build_toolbar()
	add_child(workshop)
	workshop.add_side(_build_tabs())
	_status = BFEditorUI.label("", true)
	_status.clip_text = true
	add_child(_status)
	workshop.bricks_changed.connect(_refresh_status)
	workshop.status_changed.connect(func(text: String) -> void: _status.text = text)
	workshop.structure_changed.connect(_refresh_panels)
	open_prop(BFPropData.new(), "")


func _build_toolbar() -> void:
	var bar: HFlowContainer = HFlowContainer.new()
	add_child(bar)
	_title = BFEditorUI.heading("New prop")
	_title.custom_minimum_size.x = 160.0 * BFEditorUI.scale()
	bar.add_child(_title)
	bar.add_child(BFEditorUI.button("New", _on_new, "Start an empty prop"))
	bar.add_child(BFEditorUI.button("Open", func() -> void: BFEditorUI.ask_file(self, ["*.tres ; Props"], false, load_file, true, FOLDER)))
	bar.add_child(BFEditorUI.button("Save", save, "Save to game/props"))
	bar.add_child(BFEditorUI.button("Import…", _on_import, "LDraw models (.ldr, .mpd), 3D models (.obj, .glb) and .bfprop packages"))
	bar.add_child(BFEditorUI.button("Export…", _on_export, "Save as a .bfprop package for other projects"))
	bar.add_child(VSeparator.new())
	workshop.fill_toolbar(bar)


func _build_tabs() -> TabContainer:
	var tabs: TabContainer = TabContainer.new()
	tabs.custom_minimum_size.x = 330.0 * BFEditorUI.scale()
	_behavior_panel = VBoxContainer.new()
	_steps_panel = VBoxContainer.new()
	_groups_panel = _make_panel()
	_groups_panel.value_changed.connect(func(property: StringName, value: Variant) -> void:
		history.set_value("Change prop", prop, property, value, _refresh_panels))
	for entry: Array in [["Bricks", workshop.selection_panel], ["Parts & Lights", _groups_panel], ["Behavior", _behavior_panel], ["Steps", _steps_panel]]:
		var scroll: ScrollContainer = BFEditorUI.scroll(entry[1] as Control)
		scroll.name = str(entry[0])
		tabs.add_child(scroll)
	return tabs


func _make_panel() -> BFPropertyPanel:
	var panel: BFPropertyPanel = BFPropertyPanel.new()
	panel.suggest = _suggest.get_options
	return panel


func open_prop(data: BFPropData, from_path: String) -> void:
	prop = data
	path = from_path
	history.context = prop
	workshop.open(prop)
	_title.text = prop.display_name if not prop.display_name.is_empty() else "New prop"
	_saved_state = _get_state()
	_refresh_panels()


func load_file(from: String) -> void:
	var data: BFPropData = load(from) as BFPropData
	if data == null:
		BFEditorUI.message(self, "Open prop", "This file is not a prop.")
		return
	open_prop(data, from)


func _get_state() -> int:
	return hash(BFSafeData.encode_object(prop)) + hash(prop.bricks.get_state())


func _on_new() -> void:
	if _get_state() != _saved_state:
		BFEditorUI.confirm(self, "Start a new prop? Changes that are not saved are lost.", func() -> void: open_prop(BFPropData.new(), ""))
	else:
		open_prop(BFPropData.new(), "")


func save() -> void:
	if path.is_empty():
		BFEditorUI.ask_text(self, "Name of the prop", prop.display_name, save_as)
		return
	_store()


func save_as(display_name: String) -> void:
	var id: String = BFEditorUI.to_id(display_name)
	if id.is_empty():
		return
	prop.display_name = display_name
	prop.id = StringName(id)
	path = "%s/%s.tres" % [FOLDER, id]
	if FileAccess.file_exists(path) and load(path) != prop:
		BFEditorUI.confirm(self, "'%s' already exists. Replace it?" % id, _store)
		return
	_store()


func _store() -> void:
	if BFEditorUI.save_resource(prop, path) == OK:
		BFPropVisual.forget(prop)
		BFPropThumbnail.render(prop, self)
		saved.emit(prop)
		_saved_state = _get_state()
		_title.text = prop.display_name
		_status.text = "Saved %s" % path
		if BFEditorHost.instance != null:
			BFEditorHost.instance.refresh_content()
		else:
			BF.api.content.add(&"props", prop)


# --- Import and export -------------------------------------------------------------------------

func _on_import() -> void:
	BFEditorUI.ask_file(self, ["*.ldr,*.mpd,*.dat,*.obj,*.glb,*.gltf,*.bfprop ; Models and props"], false, import_file, false)


func import_file(from: String) -> void:
	match from.get_extension().to_lower():
		"bfprop":
			var package: BFPropPackage = BFPropPackage.open(from)
			if not package.error.is_empty():
				BFEditorUI.message(self, "Import", package.error)
				return
			var stored: String = package.install()
			_palette.reload()
			load_file(stored)
		"obj", "glb", "gltf":
			_ask_mesh_size(from)
		_:
			import_model(from)


func import_model(from: String) -> void:
	var sources: Array[BFLDrawSource] = BFModelImport.open_sources(BF.api.config.part_sources)
	var model: BFModelImport = BFModelImport.read(from, sources)
	if not model.error.is_empty():
		BFEditorUI.message(self, "Import", model.error)
		return
	tool.add_set(model.bricks, Transform3D.IDENTITY)
	_palette.reload()
	view.focus_on(prop.bricks.get_aabb())
	if not model.missing.is_empty():
		BFEditorUI.message(self, "Import", "These parts were not found. Add a part source in Project:\n%s" % ", ".join(model.missing.slice(0, 20)))


## A mesh needs a size on the stud grid before bricks can connect to it.
func _ask_mesh_size(from: String) -> void:
	var triangles: PackedVector3Array = BFMeshPart.read_triangles(from)
	if triangles.is_empty():
		BFEditorUI.message(self, "Import", "The model has no triangles, or too many (limit %d)." % BFMeshPart.MAX_TRIANGLES)
		return
	var dialog: ConfirmationDialog = ConfirmationDialog.new()
	dialog.title = "Size of the part"
	var box: VBoxContainer = VBoxContainer.new()
	dialog.add_child(box)
	var spins: Array[SpinBox] = []
	for entry: Array in [["Width in studs", 2], ["Height in plates", 3], ["Depth in studs", 2]]:
		var spin: SpinBox = SpinBox.new()
		spin.min_value = 1
		spin.max_value = 64
		spin.value = entry[1]
		spins.append(spin)
		box.add_child(BFEditorUI.row([BFEditorUI.label(str(entry[0])), spin]))
	var studs: CheckBox = CheckBox.new()
	studs.text = "Studs on top"
	studs.button_pressed = true
	box.add_child(studs)
	dialog.confirmed.connect(func() -> void:
		import_mesh(from, Vector3i(int(spins[0].value), int(spins[1].value), int(spins[2].value)), studs.button_pressed))
	BFEditorUI.add_dialog(self, dialog)
	dialog.popup_centered()


func import_mesh(from: String, studs: Vector3i, with_studs: bool) -> void:
	var name: String = from.get_file().get_basename()
	var part: BFPart = BFMeshPart.make("mesh_" + BFEditorUI.to_id(name), name.capitalize(), BFMeshPart.read_triangles(from), studs, with_studs)
	if part == null:
		return
	DirAccess.make_dir_recursive_absolute(BFParts.IMPORTED)
	ResourceSaver.save(part, BFParts.IMPORTED + part.id + ".res", ResourceSaver.FLAG_COMPRESS)
	BFParts.reload()
	_palette.reload()
	_palette.choose(part.id)


func _on_export() -> void:
	if prop.bricks.size() == 0:
		BFEditorUI.message(self, "Export", "The prop has no bricks yet.")
		return
	BFEditorUI.ask_file(self, ["*.bfprop ; BrickForge prop"], true, func(to: String) -> void:
		var target: String = to if to.ends_with(".bfprop") else to + ".bfprop"
		_status.text = "Exported %s" % target if BFPropPackage.export_prop(prop, target) == OK else "The file could not be written.", false)


# --- Panels ------------------------------------------------------------------------------------

func _refresh_panels() -> void:
	_groups_panel.show_object(prop, [
		&"id", &"bricks", &"object_type", &"properties", &"steps"] as Array[StringName])
	_refresh_behavior()
	_refresh_steps()
	workshop.refresh_selection()
	workshop.draw_markers()


func _refresh_status() -> void:
	var numbers: Dictionary = prop.get_statistics()
	_status.text = "%d bricks, %s triangles. %s.   R/T/Y turn · Shift = 15° · arrows and Page Up/Down move · Ctrl+G group · F focus" % [
		numbers["bricks"], BFBinding.group_digits(numbers["triangles"] as int), numbers["rating"]]
	_refresh_steps()


func _refresh_behavior() -> void:
	BFEditorUI.clear(_behavior_panel)
	var names: PackedStringArray = PackedStringArray()
	var ids: Array[StringName] = []
	for entry: Array in PURPOSES:
		names.append(str(entry[0]))
		ids.append(entry[1] as StringName)
	# Every other object that can wear a prop.
	for id: StringName in BF.api.registry.get_ids(&"object_types"):
		var type: BFObjectType = BF.api.objects.get_type(id)
		if id not in ids and type.get_properties().any(func(property: Dictionary) -> bool: return property["name"] == "prop"):
			names.append(type.display_name)
			ids.append(id)
	_behavior_panel.add_child(BFEditorUI.heading("In the game this prop is"))
	_behavior_panel.add_child(BFEditorUI.option(names, ids.find(prop.object_type), func(index: int) -> void:
		history.set_value("Change purpose", prop, &"object_type", ids[index], _refresh_behavior)))
	var object_type: BFObjectType = BF.api.objects.get_type(prop.object_type)
	if object_type == null:
		return
	var panel: BFPropertyPanel = _make_panel()
	_behavior_panel.add_child(panel)
	var properties: Array[Dictionary] = object_type.get_properties()
	for entry: Array in BF.api.objects.get_extra_properties(object_type.source):
		properties.append({"name": String(entry[0] as StringName), "type": typeof(entry[1]), "usage": PROPERTY_USAGE_DEFAULT, "hint": 0, "hint_string": ""})
	panel.show_properties(properties, func(property: StringName) -> Variant: return get_property(property), [&"prop", &"size", &"color"] as Array[StringName], BFPropertyPanel.get_docs(object_type.source))
	panel.value_changed.connect(set_property)


func get_property(property: StringName) -> Variant:
	if prop.properties.has(property):
		return prop.properties[property]
	var type: BFObjectType = BF.api.objects.get_type(prop.object_type)
	for entry: Array in BF.api.objects.get_extra_properties(type.source):
		if entry[0] == property:
			return entry[1]
	return type.get_default(property)


func set_property(property: StringName, value: Variant) -> void:
	var values: Dictionary[StringName, Variant] = prop.properties.duplicate()
	values[property] = value
	history.set_value("Change %s" % String(property).capitalize(), prop, &"properties", values, _refresh_behavior)


func _refresh_steps() -> void:
	if _steps_panel == null or prop == null:
		return
	BFEditorUI.clear(_steps_panel)
	_steps_panel.add_child(BFEditorUI.label("Building steps are used for the build animation\nand for instructions. Bricks keep their order.", true))
	_steps_panel.add_child(BFEditorUI.button("Finish step", finish_step, "Bricks placed from now on belong to the next step"))
	var slider: HSlider = HSlider.new()
	slider.min_value = 0
	slider.max_value = prop.get_step_count()
	slider.value = slider.max_value
	slider.ticks_on_borders = true
	slider.tick_count = mini(prop.get_step_count() + 1, 30)
	slider.value_changed.connect(func(value: float) -> void:
		show_step(int(value)))
	_steps_panel.add_child(slider)
	for step: int in prop.get_step_count():
		var start: int = prop.get_step_end(step - 1) if step > 0 else 0
		_steps_panel.add_child(BFEditorUI.label("Step %d: %s" % [step + 1, describe_step(start, prop.get_step_end(step))]))


func finish_step() -> void:
	var list: PackedInt32Array = prop.steps.duplicate()
	if prop.bricks.size() > 0 and (list.is_empty() or list[-1] < prop.bricks.size()):
		list.append(prop.bricks.size())
		history.set_value("Finish step", prop, &"steps", list, _refresh_steps)


func describe_step(from: int, to: int) -> String:
	var counts: Dictionary[String, int] = {}
	for index: int in range(from, mini(to, prop.bricks.size())):
		var part: BFPart = prop.bricks.get_part(index)
		var text: String = "%s %s" % [BFBrickColors.get_color_name(prop.bricks.colors[index]), part.display_name if part != null else "?"]
		counts[text] = counts.get(text, 0) + 1
	var words: PackedStringArray = PackedStringArray()
	for text: String in counts:
		words.append("%d× %s" % [counts[text], text])
	return ", ".join(words)


func add_group(group_name: String) -> void:
	workshop.add_group(group_name)


func add_light() -> void:
	workshop.add_light()


func add_socket(socket_name: String) -> void:
	workshop.add_socket(socket_name)


func set_preview(on: bool) -> void:
	workshop.set_preview(on)


func show_step(step: int) -> void:
	workshop.show_step(step)
