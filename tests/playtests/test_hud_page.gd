extends GutTest
## M8 acceptance: shield icons instead of hearts, a moved stud counter and a new pause menu, only with the editor.

const FOLDER: String = "user://test_hud"

var _bot: BFBot
## The example game has its own screens. The tests use the built-in ones.
var _before: Dictionary[StringName, Array] = {}


func before_each() -> void:
	BF.api = (BFKernel as BFKernelService).api
	BF.api.save.new_game(0)
	BF.api.save.current_slot = -1
	BFOptions.get_default().path = "user://test_options.json"
	_bot = BFBot.new(get_tree())
	for category: StringName in [&"screens", &"hud_layouts"] as Array[StringName]:
		_before[category] = BF.api.content.get_ids(category).map(func(id: StringName) -> Resource: return BF.api.content.get_item(category, id))
	_use_defaults()


func after_each() -> void:
	BFMenus.get_default().close_all()
	BFBinding.preview = {}
	for category: StringName in _before:
		for item: Resource in _before[category]:
			BF.api.content.add(category, item)
	for file: String in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER + "/" + file)
	if FileAccess.file_exists("user://test_options.json"):
		DirAccess.remove_absolute("user://test_options.json")
	BFInputBindings.custom_keys.clear()
	BFInputBindings.custom_buttons.clear()
	BFOptions.get_default().path = "user://options.json"
	await _bot.stop()


func _use_defaults() -> void:
	for screen: BFScreenData in BFDefaultScreens.make_all():
		BF.api.content.add(&"screens", screen)
	for context: StringName in BFDefaultLayouts.CONTEXTS:
		BF.api.content.add(&"hud_layouts", BFDefaultLayouts.make_hud(context))


func _find(page: BFWidgetPage, name: String) -> BFWidgetData:
	for data: BFWidgetData in page.get_all_widgets():
		if data.name == name:
			return data
	return null


func test_shields_and_moved_studs() -> void:
	var page: BFLayoutPage = BFLayoutPage.new()
	add_child_autofree(page)
	page.folder = FOLDER
	page.open_id(&"hud_normal")
	page.select(_find(page, "Hearts"))
	page.set_property(&"shape", "shield")
	page.set_property(&"color", Color("3c8dff"))
	var studs: BFWidgetData = _find(page, "Studs")
	page.canvas.current = studs
	page.place(studs, Vector2(400, 20), studs.size)
	page.history.undo()
	assert_eq(studs.offset, Vector2(98, 50))
	page.history.redo()
	assert_true(page.save())
	BFBinding.preview = {}
	# The game uses the saved layout.
	BF.api.players.join(BFPlayer.KEYBOARD)
	var hud: BFHud = BFHud.new()
	add_child_autofree(hud)
	await _bot.frames(3)
	var hearts: BFHeartsWidget = hud.find_child("Hearts", true, false) as BFHeartsWidget
	assert_eq(hearts.shape, "shield")
	assert_eq((hud.find_child("Studs", true, false) as Control).position, Vector2(400, 20))


func test_new_pause_menu() -> void:
	var page: BFScreenPage = BFScreenPage.new()
	add_child_autofree(page)
	page.folder = FOLDER
	page.open_id(&"pause")
	page.select(_find(page, "Extras"))
	page.remove_selected()
	page.add_widget(BFDefaultScreens.button("Shop", "goto:shop", 300))
	page.add_widget(BFDefaultScreens.button("Nowhere", "goto:moon", 360))
	assert_eq(page.get_problems().size(), 1, "the screen 'moon' does not exist")
	page.remove_selected()
	assert_true(page.save())
	BFBinding.preview = {}
	BFMenus.get_default().open(&"pause")
	assert_null(BFMenus.get_default().find_child("Extras", true, false))
	assert_not_null(BFMenus.get_default().find_child("Shop", true, false))
	BFMenus.get_default().run_action("goto:shop")
	assert_eq(BFMenus.get_default().get_current(), &"shop")


func test_binding_and_animation() -> void:
	var page: BFLayoutPage = BFLayoutPage.new()
	add_child_autofree(page)
	page.folder = FOLDER
	page.open_id(&"hud_normal")
	assert_has(BFPreviewData.get_paths(), "collectibles[core.minikit].count")
	page.add_widget(BFWidgetData.make(&"core.bar", "Test", BFWidgetData.Anchor.TOP, Vector2.ZERO, Vector2(100, 20)))
	page.bind(&"value", "level.stud_meter")
	assert_eq(page.canvas.current.bindings[&"value"], "level.stud_meter")
	page.add_animation("Shake")
	page.change_keys(0, func(keys: Array[Dictionary]) -> void: keys.append({"t": 0.5, "frame": 2}))
	assert_eq(page.canvas.current.animations[0].get_frame(0.6), 2)
	await _bot.frames(2)
	assert_almost_eq((page.canvas.get_widget(page.canvas.current) as BFBarWidget).value, 0.62, 0.001)


func test_canvas_drag_follows_the_anchor() -> void:
	var canvas: BFWidgetCanvas = BFWidgetCanvas.new()
	add_child_autofree(canvas)
	canvas.size = Vector2(1200, 675)
	var data: BFWidgetData = BFWidgetData.make(&"core.image", "Box", BFWidgetData.Anchor.BOTTOM_RIGHT, Vector2(100, 100), Vector2(80, 80))
	canvas.show_widgets([data] as Array[BFWidgetData], BFHudTheme.new())
	await _bot.frames(2)
	var middle: Vector2 = canvas.get_rect_of(data).get_center()
	assert_eq(canvas.find_at(middle), data)
	canvas._press(middle)
	canvas.drag_to(middle + Vector2(-50, -50) * canvas._root.scale.x)
	assert_almost_eq(data.offset.x, 150.0, 4.1, "away from the right edge")
	assert_almost_eq(data.offset.y, 150.0, 4.1)


func test_screen_flow() -> void:
	var page: BFScreenFlowPage = BFScreenFlowPage.new()
	add_child_autofree(page)
	var buttons: Array[BFWidgetData] = BFScreenFlowPage.get_buttons(page.screens[&"title"])
	assert_eq(buttons[0].properties[&"action"], "goto:save_select")
	page.connect_button(&"title", 0, &"shop")
	assert_eq(buttons[0].properties[&"action"], "goto:shop")
	assert_eq(page.changed, [&"title"] as Array[StringName])
	page.history.undo()
	assert_eq(buttons[0].properties[&"action"], "goto:save_select")
	await _bot.frames(2)


func test_rebinding_trades_keys_and_survives() -> void:
	BF.api.players.join(BFPlayer.KEYBOARD)
	var options: BFOptions = BFOptions.get_default()
	var key: InputEventKey = InputEventKey.new()
	key.physical_keycode = KEY_J
	assert_eq(options.rebind(&"jump", key), &"attack", "the attack key was taken")
	assert_eq(BFInputBindings.get_key(&"attack"), KEY_SPACE)
	var events: Array[InputEvent] = InputMap.action_get_events(BFInputBindings.action_name(0, &"jump"))
	assert_eq((events[0] as InputEventKey).physical_keycode, KEY_J)
	assert_eq(BFBinding.fill("{prompt.jump}"), "J")
	options.set_value("music", 0.3)
	BFInputBindings.custom_keys.clear()
	options.values["music"] = 1.0
	options.load_file()
	assert_eq(BFInputBindings.get_key(&"jump"), KEY_J)
	assert_almost_eq(float(options.values["music"]), 0.3, 0.001)
	options.set_value("music", BFOptions.DEFAULTS["music"])


func test_broken_option_files_are_harmless() -> void:
	var options: BFOptions = BFOptions.get_default()
	var file: FileAccess = FileAccess.open(options.path, FileAccess.WRITE)
	file.store_string('{"values": {"music": "loud", "shadows": 7, "volume": 99, "evil": 1}, "keys": {"jump": "x", "attack": -50, "special": 1e30, "../Bad": 4, "fly": 3}, "buttons": []}')
	file.close()
	options.load_file()
	assert_eq(options.values["shadows"], "high")
	assert_eq(options.values["volume"], 1.0)
	assert_false(options.values.has("evil"))
	assert_eq(BFInputBindings.custom_keys, {&"fly": 3} as Dictionary[StringName, int], "Only good codes. The action may belong to a module that is off.")
	BFInputBindings.custom_keys.clear()
	options.values = BFOptions.DEFAULTS.duplicate()


func test_context_follows_the_game() -> void:
	assert_eq(BFHud.get_context(0), &"normal")
	BF.api.hud.context = &"my_module"
	assert_eq(BFHud.get_context(0), &"my_module")
	BF.api.hud.context = &"normal"
	assert_eq(BFHud.find_layout(&"hub").id, &"hud_hub")
	assert_null(BFHud.find_layout(&"my_module"), "the normal layout is used then")


func test_stud_counter_shows_the_stud_or_an_icon() -> void:
	var widget: BFStudCounterWidget = BFWidget.create(BFWidgetData.make(&"core.stud_counter", "Studs", BFWidgetData.Anchor.TOP_LEFT, Vector2.ZERO, Vector2(200, 34)), 0, BFHudTheme.new()) as BFStudCounterWidget
	add_child_autofree(widget)
	widget.size = Vector2(200, 34)
	widget.color = Color.HOT_PINK
	await wait_process_frames(2)
	var stud: MeshInstance3D = widget.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	assert_eq(stud.mesh, BFStudKind.get_mesh(), "the same model as in levels")
	assert_eq((stud.material_override as StandardMaterial3D).albedo_color, Color.HOT_PINK)
	var before: Basis = stud.basis
	await wait_process_frames(3)
	assert_ne(stud.basis, before, "it turns")
	widget.icon = PlaceholderTexture2D.new()
	await wait_process_frames(2)
	assert_eq(widget.find_children("*", "SubViewport", true, false).size(), 0, "an own icon replaces it")
	widget.icon = null
	await wait_process_frames(2)
	assert_eq(widget.find_children("*", "SubViewport", true, false).size(), 1)
