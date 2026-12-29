@tool
class_name BFVehiclePage
extends BFContentPage
## The Vehicle Editor: a build bay with bricks, driving values, weapons and a test drive.

## Starting values for each type of vehicle.
const TYPES: Array[Array] = [
	["Car", &"core.ground", {&"max_speed": 16.0, &"acceleration": 18.0, &"turn_speed": 170.0, &"grip": 0.7, &"group": "Cars"}],
	["Bike", &"core.ground", {&"max_speed": 19.0, &"acceleration": 24.0, &"turn_speed": 230.0, &"grip": 0.85, &"max_hearts": 3, &"group": "Cars"}],
	["Walker", &"core.walker", {&"max_speed": 7.0, &"acceleration": 16.0, &"turn_speed": 140.0, &"grip": 1.0, &"max_hearts": 8, &"group": "Walkers"}],
	["Plane", &"core.air", {&"max_speed": 18.0, &"acceleration": 14.0, &"turn_speed": 120.0, &"grip": 0.6, &"camera_distance": 10.0, &"group": "Planes"}],
	["Spaceship", &"core.space", {&"max_speed": 22.0, &"acceleration": 20.0, &"turn_speed": 140.0, &"grip": 0.35, &"camera_distance": 10.0, &"group": "Spaceships"}],
	["Boat", &"core.water", {&"max_speed": 12.0, &"acceleration": 9.0, &"turn_speed": 100.0, &"grip": 0.35, &"group": "Boats"}],
	["Animal", &"core.mount", {&"max_speed": 10.0, &"acceleration": 22.0, &"turn_speed": 260.0, &"grip": 1.0, &"jump_height": 2.2, &"chase_camera": false, &"engine_sound": &"", &"group": "Animals"}],
]

var workshop: BFBrickWorkshop

var _drive_panel: VBoxContainer = VBoxContainer.new()
var _weapon_panel: VBoxContainer = VBoxContainer.new()
var _model_panel: VBoxContainer = VBoxContainer.new()
var _unlock_panel: VBoxContainer = VBoxContainer.new()
var _creature: Node3D


func _ready() -> void:
	setup_page(&"vehicles", "vehicle", _get_picture)
	workshop = BFBrickWorkshop.new(history)
	workshop.extra_actions = [
		[["Make wheel", make_wheel, "The selected bricks roll and steer"], ["Make propeller", make_propeller, "The selected bricks spin while driving"], ["Make leg", make_leg, "The selected bricks swing while walking"]],
		[["Seat here", add_seat, "The next rider sits on top of the selected bricks"], ["Muzzle here", add_muzzle, "Shots leave from the selected bricks"], ["Exhaust here", func() -> void: workshop.add_socket("exhaust"), "Sparks while boosting"]],
	]
	var bar: HFlowContainer = HFlowContainer.new()
	add_child(bar)
	bar.add_child(_title)
	bar.add_child(BFEditorUI.button("Save", save))
	bar.add_child(BFEditorUI.button("▶ Test drive", func() -> void:
		if save():
			try_out({"kind": "vehicle"}), "Drive it on the test course"))
	bar.add_child(BFEditorUI.button("Use a prop…", func() -> void: BFEditorUI.ask_file(self, ["*.tres ; Props"], false, load_model, true, "res://game/props"), "Start with a copy of a prop"))
	bar.add_child(BFEditorUI.button("Import…", func() -> void: BFEditorUI.ask_file(self, ["*.ldr,*.mpd,*.dat ; LDraw models"], false, import_model, false), "LDraw models"))
	bar.add_child(VSeparator.new())
	workshop.fill_toolbar(bar)
	var split: HSplitContainer = HSplitContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(split)
	split.add_child(library)
	workshop.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.add_child(workshop)
	var tabs: TabContainer = TabContainer.new()
	tabs.custom_minimum_size.x = 390.0 * BFEditorUI.scale()
	for entry: Array in [["Bricks", workshop.selection_panel], ["Driving", _drive_panel], ["Weapons", _weapon_panel], ["Parts & Lights", _model_panel], ["Unlock", _unlock_panel]]:
		var scroll: ScrollContainer = BFEditorUI.scroll(entry[1] as Control)
		scroll.name = str(entry[0])
		tabs.add_child(scroll)
	workshop.add_side(tabs)
	add_child(_status)
	workshop.bricks_changed.connect(_refresh_problems)
	workshop.structure_changed.connect(queue_refresh)
	_suggest.extra[&"muzzles"] = func() -> PackedStringArray: return PackedStringArray(get_def().model.sockets.keys())
	_suggest.extra[&"type"] = func() -> PackedStringArray: return PackedStringArray(BF.api.registry.get_ids(&"vehicle_types"))
	BFPropertyPanel.resource_choices[&"BFVehicleWeapon"] = get_weapon_choices
	open_first()


static func _get_picture(def: Resource) -> Texture2D:
	return BFPortraits.get_picture("v:%s:" % def.get(&"id"), BFVehicleVisual.create.bind(def), (def as BFVehicleDef).get_bounds())


func _make_new() -> Resource:
	return BFVehicleDef.new()


func get_def() -> BFVehicleDef:
	return item as BFVehicleDef


func _show_item() -> void:
	if get_def().model == null:
		get_def().model = BFPropData.new()
	workshop.open(get_def().model)
	if not get_def().has_bricks():
		workshop.view.focus_on(AABB(Vector3(-1.5, 0.0, -2.0), Vector3(3.0, 1.5, 4.0)))
	# Arrow on the ground that shows the front.
	workshop.view.draw_lines(&"front", PackedVector3Array([
		Vector3(0, 0.02, 1.0), Vector3(0, 0.02, 3.4), Vector3(0, 0.02, 3.4), Vector3(-0.4, 0.02, 2.9), Vector3(0, 0.02, 3.4), Vector3(0.4, 0.02, 2.9)]), Color("40d070"))


func _refresh() -> void:
	BFEditorUI.clear(_drive_panel)
	var names: PackedStringArray = PackedStringArray(["Use values of…"])
	for type: Array in TYPES:
		names.append(str(type[0]))
	_drive_panel.add_child(BFEditorUI.option(names, 0, func(index: int) -> void:
		if index > 0:
			use_type(index - 1)))
	make_panel(_drive_panel, get_def(), [&"id", &"model", &"weapons", &"unlock"] as Array[StringName])
	BFEditorUI.clear(_weapon_panel)
	_weapon_panel.add_child(BFEditorUI.label("The attack button uses the weapon that works on the target.\nTags decide what a weapon can destroy, for example explosive\nfor silver objects.", true))
	make_panel(_weapon_panel, get_def(), [], [&"weapons"] as Array[StringName])
	BFEditorUI.clear(_model_panel)
	make_panel(_model_panel, get_def().model, [], [&"groups", &"lights", &"emitters", &"sockets"] as Array[StringName])
	BFEditorUI.clear(_unlock_panel)
	make_panel(_unlock_panel, get_def().unlock)
	_show_creature()
	_refresh_problems()


func _refresh_problems() -> void:
	var problems: PackedStringArray = get_def().get_problems()
	var numbers: Dictionary = get_def().model.get_statistics()
	_status.text = "%d bricks, %s.   %s" % [numbers["bricks"], numbers["rating"], "✔ No problems" if problems.is_empty() else "✘ " + "   ✘ ".join(problems)]


## Animals have no bricks, so the view shows the finished creature.
func _show_creature() -> void:
	if is_instance_valid(_creature):
		_creature.queue_free()
	_creature = null
	if get_def().type == &"core.mount" and not get_def().has_bricks():
		_creature = BFVehicleVisual.create(get_def())
		workshop.view.root.add_child(_creature)


## Sets sensible values for a kind of vehicle.
func use_type(index: int) -> void:
	var values: Dictionary = (TYPES[index][2] as Dictionary).duplicate()
	values[&"type"] = TYPES[index][1]
	var before: Dictionary = {}
	for key: StringName in values:
		before[key] = get_def().get(key)
	var def: BFVehicleDef = get_def()
	history.commit("Change vehicle type", _apply.bind(def, values), _apply.bind(def, before))


func _apply(def: BFVehicleDef, values: Dictionary) -> void:
	for key: StringName in values:
		def.set(key, values[key])
	queue_refresh()


# --- Special bricks ----------------------------------------------------------------------------

func _make_group_name(base: String) -> String:
	var number: int = 1
	while get_def().model.get_group(StringName("%s_%d" % [base, number])) >= 0:
		number += 1
	return "%s_%d" % [base, number]


func make_wheel() -> void:
	workshop.add_group(_make_group_name("wheel"), {&"motion": "spin", &"axis": Vector3.RIGHT, &"amount": 0.0})


func make_propeller() -> void:
	# The thin side of the bricks is the axis.
	var size: Vector3 = workshop.tool.get_selection_aabb().size
	var axis: Vector3 = Vector3.UP if size.y < minf(size.x, size.z) else (Vector3.BACK if size.z <= size.x else Vector3.RIGHT)
	workshop.add_group(_make_group_name("propeller"), {&"motion": "spin", &"axis": axis, &"amount": 0.0})


func make_leg() -> void:
	var box: AABB = workshop.tool.get_selection_aabb()
	workshop.add_group(_make_group_name("leg"), {&"pivot": Vector3(box.get_center().x, box.end.y, box.get_center().z), &"amount": 0.0})


func add_seat() -> void:
	var box: AABB = workshop.tool.get_selection_aabb()
	var index: int = 0
	while get_def().model.sockets.has(BFVehicleDef.get_seat_name(index)):
		index += 1
	workshop.set_socket(BFVehicleDef.get_seat_name(index), Vector3(box.get_center().x, box.end.y, box.get_center().z))
	if index + 1 > get_def().seats:
		change(get_def(), &"seats", index + 1)


func add_muzzle() -> void:
	var box: AABB = workshop.tool.get_selection_aabb()
	var index: int = 1
	while get_def().model.sockets.has(StringName("muzzle_%d" % index)):
		index += 1
	workshop.set_socket(StringName("muzzle_%d" % index), Vector3(box.get_center().x, box.get_center().y, box.end.z))


func get_weapon_choices() -> Array:
	var result: Array = []
	for entry: Array in [
		["Blaster", {}],
		["Missiles (silver)", {&"tags": [&"explosive"], &"damage": 4, &"cooldown": 1.0, &"speed": 20.0, &"blast_radius": 2.5, &"is_homing": true, &"color": Color("ffb040"), &"size": 0.22}],
		["Laser (gold)", {&"tags": [&"laser"], &"color": Color("ff3030"), &"cooldown": 0.15, &"speed": 60.0, &"damage": 1}],
		["Flame thrower", {&"tags": [&"heat"], &"color": Color("ff8a20"), &"cooldown": 0.08, &"speed": 16.0, &"range_in_meters": 9.0, &"damage": 1, &"size": 0.25}],
		["Ice cannon", {&"tags": [&"ice"], &"color": Color("a0f0ff"), &"cooldown": 0.6, &"size": 0.25}],
	]:
		result.append([entry[0], _make_weapon.bind(str(entry[0]), entry[1])])
	return result


func _make_weapon(title: String, values: Dictionary) -> Resource:
	var weapon: BFVehicleWeapon = BFVehicleWeapon.new()
	weapon.display_name = title.get_slice(" (", 0)
	for key: StringName in values:
		if key == &"tags":
			weapon.tags.assign(values[key] as Array)
		else:
			weapon.set(key, values[key])
	for socket: StringName in get_def().model.sockets:
		if String(socket).begins_with("muzzle"):
			weapon.muzzles.append(socket)
	return weapon


# --- Files -------------------------------------------------------------------------------------

func load_model(path: String) -> void:
	var source: BFPropData = load(path) as BFPropData
	if source == null:
		BFEditorUI.message(self, "Use a prop", "This file is not a prop.")
		return
	set_model(source.duplicate(true) as BFPropData)


func import_model(path: String) -> void:
	var model: BFModelImport = BFModelImport.read(path, BFModelImport.open_sources(BF.api.config.part_sources))
	if not model.error.is_empty():
		BFEditorUI.message(self, "Import", model.error)
		return
	workshop.tool.add_set(model.bricks, Transform3D.IDENTITY)
	workshop.palette.reload()
	workshop.view.focus_on(get_def().model.bricks.get_aabb())


func set_model(model: BFPropData) -> void:
	model.resource_path = ""
	history.set_value("Change model", get_def(), &"model", model, func() -> void:
		workshop.open(get_def().model)
		queue_refresh())


func save() -> bool:
	var is_saved: bool = super()
	if is_saved:
		BFPropVisual.forget(get_def().model)
		BFPortraits.forget("v:%s:" % get_def().id)
		library.refresh()
	return is_saved
