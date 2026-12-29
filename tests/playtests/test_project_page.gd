extends GutTest
## Game settings and default controls without the inspector of Godot.

const CONFIG: String = "user://test_project_config.tres"

var _page: BFProjectPage
var _config: BFGameConfig


func before_each() -> void:
	BF.api = (BFKernel as BFKernelService).api
	_config = BF.api.config
	BF.api.config = _config.duplicate(true) as BFGameConfig
	_page = BFProjectPage.new()
	_page.config_path = CONFIG
	add_child_autofree(_page)


func after_each() -> void:
	BF.api.config = _config
	BFInputBindings.project_keys = _config.default_keys
	DirAccess.remove_absolute(CONFIG)


func test_change_save_and_undo() -> void:
	var name_before: String = _page.config.game_name
	_page.change_setting(&"game_name", "My Game")
	_page.change_setting(&"lives", 5)
	_page.save()
	var saved: BFGameConfig = ResourceLoader.load(CONFIG, "", ResourceLoader.CACHE_MODE_IGNORE) as BFGameConfig
	assert_eq([saved.game_name, saved.lives], ["My Game", 5])
	_page.history.undo()
	_page.history.undo()
	assert_eq(_page.config.game_name, name_before)
	_page.change_window(&"splash_color", Color.RED)
	_page.history.undo()
	assert_ne(_page._window_values[&"splash_color"], Color.RED)
	await wait_physics_frames(2)


func test_controls_are_swapped_and_used_by_the_game() -> void:
	_page.set_control(&"jump", &"default_keys", KEY_J)
	assert_eq(_page.get_control(&"jump", &"default_keys"), KEY_J)
	assert_eq(_page.get_control(&"attack", &"default_keys"), KEY_SPACE, "attack used J before")
	BFInputBindings.project_keys = _page.config.default_keys
	assert_eq(BFInputBindings.get_key(&"jump"), KEY_J)
	BFInputBindings.custom_keys[&"jump"] = KEY_F
	assert_eq(BFInputBindings.get_key(&"jump"), KEY_F, "the choice of the player wins")
	BFInputBindings.custom_keys.clear()
	_page.reset_controls()
	assert_eq(_page.get_control(&"jump", &"default_keys"), KEY_SPACE)
	await wait_physics_frames(2)


func test_waiting_for_a_key() -> void:
	_page._waiting = [&"swap", &"default_keys"]
	var press: InputEventKey = InputEventKey.new()
	press.physical_keycode = KEY_R
	press.pressed = true
	_page._input(press)
	assert_eq(_page.get_control(&"swap", &"default_keys"), KEY_R)
	assert_true(_page._waiting.is_empty())
	await wait_physics_frames(2)
