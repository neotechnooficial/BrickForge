extends GutTest
## M5 acceptance: make a character with a print, two abilities and an outfit, and play it.

var _bot: BFBot
var _page: BFCharacterPage


func before_each() -> void:
	BF.api = (BFKernel as BFKernelService).api
	BF.api.save.new_game(0)
	BF.api.players.join(BFPlayer.KEYBOARD)
	_bot = BFBot.new(get_tree())
	_page = BFCharacterPage.new()
	add_child_autofree(_page)
	_page.folder = "user://test_characters"


func after_each() -> void:
	BFTestLevel.forget([&"t_star_girl", &"t_star_girl_2"] as Array[StringName])
	BF.api.content.remove(&"levels", &"test_course")
	for file: String in DirAccess.get_files_at("user://test_characters"):
		DirAccess.remove_absolute("user://test_characters/" + file)
	await _bot.stop()
	BF.api.save.directory = "user://saves"
	BF.api.save.current_slot = -1


func test_create_character_and_play() -> void:
	_page.create("T Star Girl")
	var def: BFCharacterDef = _page.get_def()
	assert_eq(def.id, &"t_star_girl")
	_page.change(def.appearance, &"torso", Color("7030a0"))
	_page.prints.add_shape("star")
	_page.prints.set_layer_value(&"fill", Color.GOLD)
	_page.prints.set_pen(true)
	_page.prints.press(Vector2(0.1, 0.1))
	for step: int in 5:
		_page.prints.drag(Vector2(0.1 + step * 0.05, 0.2))
	_page.prints.release()
	assert_eq(def.appearance.torso_art.layers.size(), 2)
	assert_not_null(def.appearance.torso_art.get_texture())
	_page.toggle_tag(&"double_jump")
	_page.add_ability("Bomb")
	_page.add_ability("Telekinetic push")
	assert_eq(def.abilities.size(), 2)
	assert_true(&"explosive" in def.get_all_tags())
	_page.add_outfit("Winter")
	_page.change(_page.get_look(), &"torso", Color.WHITE)
	assert_eq(def.appearance.torso, Color("7030a0"), "Outfits do not change the normal look.")
	assert_eq(def.variants[0].appearance.torso, Color.WHITE)
	assert_eq(_page.get_problems().size(), 0)
	assert_true(_page.is_changed())
	assert_true(_page.save())
	assert_false(_page.is_changed())
	var stored: BFCharacterDef = ResourceLoader.load("user://test_characters/t_star_girl.tres", "", ResourceLoader.CACHE_MODE_IGNORE) as BFCharacterDef
	assert_eq(stored.variants.size(), 1)
	assert_eq(stored.appearance.torso_art.layers.size(), 2)
	assert_eq(BFPlaytest.run_course(stored, "character"), OK)
	assert_true(await _bot.wait_for(func() -> bool: return BFLevel.current != null and _bot.character() != null and not BF.api.flow.is_loading(), 10.0))
	assert_eq(_bot.character().def.id, &"t_star_girl")
	assert_true(await _bot.walk_to(Vector3(-10, 0, -1.5), 1.0))
	_bot.character().face_towards(Vector3(-10, 0, -4))
	await _bot.tap(&"special")
	assert_true(await _bot.wait_for(func() -> bool: return BFLevel.current.find_object(&"silver") == null, 4.0), "The new bomb breaks silver.")


func test_undo_and_copy() -> void:
	_page.create("T Star Girl")
	var def: BFCharacterDef = _page.get_def()
	var before: Color = def.appearance.torso
	_page.change(def.appearance, &"torso", Color.BLACK)
	_page.randomize_look()
	_page.history.undo()
	_page.history.undo()
	assert_eq(def.appearance.torso, before)
	_page.history.redo()
	assert_eq(def.appearance.torso, Color.BLACK)
	_page.save()
	_page.copy_from(&"t_star_girl", "T Star Girl 2")
	_page.change(_page.get_def().appearance, &"torso", Color.RED)
	assert_eq(def.appearance.torso, Color.BLACK, "The copy is independent.")


func test_painter_layers() -> void:
	_page.create("T Star Girl")
	var paint: BFPrintEditor = _page.prints
	paint.add_shape("rectangle")
	paint.add_shape("ellipse")
	assert_eq(paint.selected, 1)
	paint.move_layer(-1)
	assert_eq(paint.art.layers[0].shape, "ellipse")
	paint.press(Vector2(0.5, 0.5))
	paint.drag(Vector2(0.7, 0.6))
	paint.release()
	assert_almost_eq(paint.art.layers[1].position.x, 0.7, 0.01)
	paint.delete_layer()
	assert_eq(paint.art.layers.size(), 1)
	_page.choose_surface(&"right_leg", &"front")
	await wait_process_frames(2)
	assert_eq(paint.art.layers.size(), 0)
	paint.add_shape("heart")
	assert_not_null(_page.get_def().appearance.legs_art)
