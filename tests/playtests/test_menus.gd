extends GutTest
## Title -> save slot -> level -> pause -> leave, using menu actions.

var _bot: BFBot


func before_each() -> void:
	BF.api = (BFKernel as BFKernelService).api
	BFTestLevel.add_slice()
	BF.api.save.directory = "user://test_saves_menus"
	BF.api.save.delete_slot(0)
	_bot = BFBot.new(get_tree())


func after_each() -> void:
	BFTestLevel.remove_slice()
	BFMenus.get_default().close_all()
	await _bot.stop()
	BF.api.save.delete_slot(0)
	BF.api.save.current_slot = -1
	BF.api.save.directory = "user://saves"


func test_menu_loop() -> void:
	var menus: BFMenus = BFMenus.get_default()
	BFMenuActions.go_to_title()
	assert_true(await _bot.wait_for(func() -> bool: return menus.get_current() == &"title", 8.0))
	menus.run_action("goto:save_select")
	await _bot.frames(3)
	assert_not_null(get_viewport().gui_get_focus_owner(), "a button has focus for gamepads")
	menus.run_action("slot:0")
	assert_true(BF.api.save.has_slot(0))
	assert_eq(menus.get_current(), &"level_select")
	menus.run_action("play:slice")
	assert_false(menus.is_open())
	assert_true(await _bot.wait_for(func() -> bool: return BFLevel.current != null and not BF.api.flow.is_loading(), 10.0))
	menus.open(&"pause")
	assert_true(get_tree().paused)
	menus.run_action("back")
	assert_false(get_tree().paused)
	menus.run_action("leave_level")
	assert_true(await _bot.wait_for(func() -> bool: return menus.get_current() == &"level_select", 8.0))


func test_every_builtin_screen_builds() -> void:
	for screen: BFScreenData in BFDefaultScreens.make_all():
		BFMenus.get_default().open(screen.id)
		await _bot.frames(2)
		assert_eq(BFMenus.get_default().get_current(), screen.id)
		BFMenus.get_default().close_all()
