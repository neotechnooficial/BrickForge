extends GutTest
## Own icons of characters, and the character screen of Free Play.

const CAST: Array[StringName] = [&"t_a", &"t_b"]

var _bot: BFBot
var _level: BFLevel
var _others: Dictionary[StringName, Resource] = {}


func before_each() -> void:
	BF.api = (BFKernel as BFKernelService).api
	BF.api.save.new_game(0)
	BF.api.players.join(BFPlayer.KEYBOARD)
	_bot = BFBot.new(get_tree())
	for id: StringName in BF.api.content.get_ids(&"characters"):
		_others[id] = BF.api.content.get_item(&"characters", id)
		BF.api.content.remove(&"characters", id)
	BFTestLevel.character(&"t_a")
	BFTestLevel.character(&"t_b")
	var shop: BFCharacterDef = BFTestLevel.character(&"t_shop")
	shop.unlock.kind = BFUnlockRule.Kind.BUY
	shop.unlock.price = 5000


func after_each() -> void:
	if is_instance_valid(_level):
		_level.free()
	for id: StringName in BF.api.content.get_ids(&"characters"):
		BF.api.content.remove(&"characters", id)
	for id: StringName in _others:
		BF.api.content.add(&"characters", _others[id])
	_others.clear()
	await _bot.stop()
	BF.api.save.current_slot = -1


func _open() -> BFCharacterGrid:
	_level = BFTestLevel.open(get_tree(), BFTestLevel.data(), CAST, true)
	await _bot.frames(20)
	return await _hold()


func _hold() -> BFCharacterGrid:
	_bot.hold(&"character_wheel", true)
	await _bot.frames(3)
	var found: Array[Node] = get_tree().root.find_children("*", "BFCharacterGrid", true, false)
	assert_eq(found.size(), 1)
	return found[0] as BFCharacterGrid if not found.is_empty() else null


## Held long enough, so releasing chooses.
func _release() -> void:
	await _bot.frames(22)
	_bot.hold(&"character_wheel", false)
	await _bot.frames(3)


func _picture(color: Color, extent: Vector2i = Vector2i(600, 300)) -> ImageTexture:
	var image: Image = Image.create_empty(extent.x, extent.y, false, Image.FORMAT_RGBA8)
	image.fill(color)
	return ImageTexture.create_from_image(image)


func _find(grid: BFCharacterGrid, id: StringName) -> int:
	return grid.entries.find_custom(func(entry: Dictionary) -> bool: return entry["id"] == id)


func test_locked_characters_are_shown_with_their_price() -> void:
	var grid: BFCharacterGrid = await _open()
	assert_eq(grid.entries.size(), 3)
	var entry: Dictionary = grid.entries[_find(grid, &"t_shop")]
	assert_false(entry["is_unlocked"])
	assert_eq(entry["price"], 5000)
	assert_false(entry["can_pay"])
	assert_eq(entry["name"], "t_shop")
	assert_ne(entry["unlock_text"], "")
	assert_eq(grid.entries[grid.selected]["id"], _bot.character().def.id, "starts at the current character")
	await _release()


func test_release_on_a_locked_character_changes_nothing() -> void:
	var grid: BFCharacterGrid = await _open()
	var before: StringName = _bot.character().def.id
	grid.select(_find(grid, &"t_shop"))
	await _release()
	assert_eq(_bot.character().def.id, before)
	assert_false(BF.api.players.get_player(0).is_in_menu)


func test_release_plays_the_selected_character() -> void:
	(BF.service(&"progress") as BFProgress).unlock_character(&"t_shop")
	var grid: BFCharacterGrid = await _open()
	for step: int in 3:
		if grid.entries[grid.selected]["id"] != &"t_shop":
			await _bot.tap(&"move_right", 3)
	assert_eq(grid.entries[grid.selected]["id"], &"t_shop")
	await _release()
	assert_eq(_bot.character().def.id, &"t_shop")


func test_moving_and_scrolling_with_many_characters() -> void:
	for index: int in 97:
		BFTestLevel.character(StringName("t_many_%d" % index))
	var grid: BFCharacterGrid = await _open()
	assert_eq(grid.entries.size(), 100)
	grid.set_process(false)
	for extent: Vector2 in [Vector2(1152, 648), Vector2(576, 648), Vector2(576, 324), Vector2(3840, 2160)] as Array[Vector2]:
		grid.size = extent
		grid.select(0)
		for step: int in 100:
			grid.move(Vector2i.DOWN)
			grid._update_layout()
			assert_true(Rect2(Vector2.ZERO, extent).encloses(grid.get_cell_rect(grid.selected).grow(grid._cell * 0.15)), "the selected icon is on the screen")
		@warning_ignore("integer_division")
		assert_eq(grid.selected / grid._columns, grid._rows - 1, "down reaches the last row")
		grid.select(99)
		grid._update_layout()
		assert_eq(grid.get_index_at(grid.get_cell_rect(99).get_center()), 99)
		var first: Rect2 = grid.get_cell_rect((grid._rows - 1) * grid._columns)
		assert_almost_eq(first.position.x + grid.get_cell_rect(99).end.x, extent.x, 0.1, "the last row is centered")
		grid.move(Vector2i.RIGHT)
		assert_eq(grid.selected, 0, "right continues at the start")
	grid.set_process(true)
	await _release()


func test_mouse_selects_only_when_it_moves() -> void:
	var grid: BFCharacterGrid = await _open()
	grid.set_process(false)
	var target: int = _find(grid, &"t_shop")
	var before: int = grid.selected
	var place: Vector2 = grid.get_cell_rect(target).get_center()
	grid._mouse = Vector2.INF
	grid._read_mouse(place)
	assert_eq(grid.selected, before, "a resting mouse does nothing")
	grid._read_mouse(place + Vector2(5.0, 0.0))
	assert_eq(grid.selected, target)
	grid.set_process(true)
	await _release()


func test_every_unlock_rule_has_a_text() -> void:
	var progress: BFProgress = BF.service(&"progress") as BFProgress
	var rule: BFUnlockRule = (BF.api.content.get_item(&"characters", &"t_shop") as BFCharacterDef).unlock
	for kind: BFUnlockRule.Kind in BFUnlockRule.Kind.values() as Array[int]:
		rule.kind = kind
		assert_eq(progress.get_unlock_text(&"characters", &"t_shop").is_empty(), kind == BFUnlockRule.Kind.START)
	rule.kind = BFUnlockRule.Kind.TOKEN
	var before: String = progress.get_unlock_text(&"characters", &"t_shop")
	progress.add_token(&"t_shop")
	assert_ne(progress.get_unlock_text(&"characters", &"t_shop"), before, "the token was found")


func test_own_icon_is_used_everywhere() -> void:
	var def: BFCharacterDef = BF.api.content.get_item(&"characters", &"t_a") as BFCharacterDef
	assert_null(BFPortraits.get_icon(def))
	assert_false(BFPortraits.is_icon(BFPortraits.get_character(def)))
	def.icon = _picture(Color.RED)
	var icon: Texture2D = BFPortraits.get_character(def)
	assert_true(BFPortraits.is_icon(icon))
	assert_eq(icon.get_width(), icon.get_height(), "wide pictures become a square")
	var grid: BFCharacterGrid = await _open()
	assert_eq(grid.entries[_find(grid, &"t_a")]["icon"], icon)
	await _release()
	_level.swap_in(BF.api.players.get_player(0), &"t_a")
	assert_eq(BFBinding.read("player.portrait", 0), icon)
	var party: Array = BFBinding.read("player.party", 0)
	assert_true(party.any(func(member: Dictionary) -> bool: return member["portrait"] == icon))
	var shop: BFCharacterDef = BF.api.content.get_item(&"characters", &"t_shop") as BFCharacterDef
	shop.icon = _picture(Color.BLUE)
	assert_eq(BFProgressMenus.list_shop("characters")[0]["icon"], BFPortraits.get_icon(shop))


func test_outfits_can_have_their_own_icon() -> void:
	var def: BFCharacterDef = BF.api.content.get_item(&"characters", &"t_a") as BFCharacterDef
	var outfit: BFCharacterVariant = BFCharacterVariant.new()
	outfit.id = &"winter"
	outfit.appearance = BFFigureAppearance.new()
	def.variants = [outfit]
	def.icon = _picture(Color.RED)
	assert_eq(BFPortraits.get_icon(def, outfit.appearance), BFPortraits.get_icon(def), "keeps the icon of the character")
	outfit.icon = _picture(Color.GREEN)
	assert_ne(BFPortraits.get_icon(def, outfit.appearance), BFPortraits.get_icon(def))


func test_short_press_stays_open_until_accept_or_cancel() -> void:
	(BF.service(&"progress") as BFProgress).unlock_character(&"t_shop")
	var player: BFPlayer = BF.api.players.get_player(0)
	var grid: BFCharacterGrid = await _open()
	_bot.hold(&"character_wheel", false)
	await _bot.frames(3)
	assert_true(is_instance_valid(grid) and player.is_in_menu)
	grid.select(_find(grid, &"t_shop"))
	_bot.hold(&"jump", true)
	await _bot.frames(5)
	assert_eq(_bot.character().def.id, &"t_shop")
	assert_true(player.is_in_menu, "accept does not make the hero jump")
	assert_true(_bot.character().is_on_floor())
	_bot.hold(&"jump", false)
	await _bot.frames(3)
	assert_false(player.is_in_menu)
	grid = await _hold()
	_bot.hold(&"character_wheel", false)
	await _bot.frames(3)
	grid.select(_find(grid, &"t_a"))
	await _bot.tap(&"special")
	await _bot.frames(3)
	assert_false(is_instance_valid(grid))
	assert_eq(_bot.character().def.id, &"t_shop", "cancel changes nothing")


func test_accept_on_a_locked_character_keeps_the_screen() -> void:
	var grid: BFCharacterGrid = await _open()
	grid.select(_find(grid, &"t_shop"))
	assert_true(grid.entries[grid.selected]["is_for_sale"])
	assert_false(grid.accept())
	assert_true(is_instance_valid(grid) and not grid.is_queued_for_deletion())
	await _release()


func test_character_of_another_player_is_crossed_out() -> void:
	BF.api.players.join(1)
	var grid: BFCharacterGrid = await _open()
	var other: BFCharacter = BF.api.players.get_player(1).active_character as BFCharacter
	grid.select(_find(grid, other.def.id))
	assert_true(grid.entries[grid.selected]["is_taken"])
	assert_false(grid.accept())
	await _release()


func test_borders_of_theme_and_character() -> void:
	var look: BFHudTheme = BFHudTheme.new()
	var def: BFCharacterDef = BF.api.content.get_item(&"characters", &"t_a") as BFCharacterDef
	assert_eq(BFPortraits.get_border(def, look), look.icon_border_color)
	look.icon_border = false
	assert_eq(BFPortraits.get_border(def, look).a, 0.0)
	def.icon_border = "color"
	def.icon_border_color = Color.RED
	assert_eq(BFPortraits.get_border(def, look), Color.RED)
	look.icon_border = true
	def.icon_border = "none"
	assert_eq(BFPortraits.get_border(def, look).a, 0.0)


func test_every_body_knows_its_face() -> void:
	for body: StringName in BF.api.registry.get_ids(&"body_types"):
		var def: BFCharacterDef = BFCharacterDef.new()
		def.body_type = body
		var visual: BFCharacterVisual = (BF.api.registry.get_entry(&"body_types", body) as GDScript).new()
		add_child_autofree(visual)
		visual.build(def, def.appearance)
		var face: AABB = visual.get_face_box()
		assert_between(face.get_center().y, def.height * 0.4, def.height * 1.1, "%s: at the height of the head" % body)
		assert_almost_eq(face.get_center().x, 0.0, 0.02, "%s: in the middle" % body)


func _sell_at(place: String) -> void:
	var settings: BFEconomySettings = BFEconomySettings.make_default()
	settings.buy_characters = place
	BF.api.config.module_settings[&"core.collectibles"] = settings


func test_buying_on_the_character_screen() -> void:
	var before: Resource = BF.api.config.module_settings.get(&"core.collectibles")
	_sell_at("character_screen")
	var progress: BFProgress = BF.service(&"progress") as BFProgress
	progress.add_studs(6000)
	assert_eq(progress.get_unlock_text(&"characters", &"t_shop"), "Buy it on the character screen")
	assert_false(BFProgressMenus._is_category_open("characters"), "not in the shop")
	var grid: BFCharacterGrid = await _open()
	grid.select(_find(grid, &"t_shop"))
	await _release()
	assert_true(is_instance_valid(grid), "letting the button go does not buy")
	assert_false(progress.is_character_unlocked(&"t_shop"))
	await _bot.tap(&"jump")
	assert_false(progress.is_character_unlocked(&"t_shop"), "the first press only asks")
	await _bot.tap(&"jump")
	assert_true(progress.is_character_unlocked(&"t_shop"))
	assert_eq(progress.get_studs(), 1000)
	assert_eq(grid.entries[grid.selected]["id"], &"t_shop")
	await _bot.tap(&"jump")
	await _bot.frames(3)
	assert_eq(_bot.character().def.id, &"t_shop", "then it can be played")
	BF.api.config.module_settings[&"core.collectibles"] = before


func test_too_expensive_characters_stay_locked() -> void:
	var before: Resource = BF.api.config.module_settings.get(&"core.collectibles")
	_sell_at("both")
	assert_true(BFProgressMenus._is_category_open("characters"))
	var grid: BFCharacterGrid = await _open()
	grid.select(_find(grid, &"t_shop"))
	grid.accept()
	grid.accept()
	assert_false((BF.service(&"progress") as BFProgress).is_character_unlocked(&"t_shop"))
	grid._close()
	_bot.hold(&"character_wheel", false)
	BF.api.config.module_settings[&"core.collectibles"] = before


func test_old_shop_switch_is_understood() -> void:
	var settings: BFEconomySettings = BFEconomySettings.new()
	settings.set(&"sells_characters", false)
	assert_eq(settings.buy_characters, "nowhere")


func test_every_design_fits_the_screen() -> void:
	for index: int in 30:
		BFTestLevel.character(StringName("t_many_%d" % index))
	var grid: BFCharacterGrid = await _open()
	grid.set_process(false)
	for details: String in ["top", "bottom", "left", "right"]:
		for columns: int in [0, 4, 12]:
			for extent: Vector2 in [Vector2(1152, 648), Vector2(576, 648), Vector2(1512, 648)] as Array[Vector2]:
				grid.design = BFCharacterScreenLook.new()
				grid.design.details = details
				grid.design.columns = columns
				grid.design.icon_size = 200
				grid.size = extent
				for index: int in grid.entries.size():
					grid.select(index)
					grid._update_layout()
					var cell: Rect2 = grid.get_cell_rect(index)
					assert_true(cell.has_area() and Rect2(Vector2.ZERO, extent).encloses(cell), "%s %d %s" % [details, columns, extent])
					assert_true(grid._icons.grow(1.0).encloses(cell) and not grid._details.grow(-1.0).intersects(cell), "%s %d %s" % [details, columns, extent])
				if columns > 0:
					assert_lte(grid._columns, columns)
	grid.set_process(true)
	await _release()


func test_order_and_hidden_characters() -> void:
	var design: BFCharacterScreenLook = BFCharacterScreenLook.new()
	var make: Callable = func(id: StringName, is_unlocked: bool, is_for_sale: bool) -> Dictionary:
		return {"id": id, "name": String(id), "is_unlocked": is_unlocked, "is_for_sale": is_for_sale}
	var all: Array[Dictionary] = [make.call(&"c", false, false), make.call(&"b", true, false), make.call(&"a", false, true)]
	var ids: Callable = func() -> Array: return BFCharacterGrid.arrange(all, design).map(func(entry: Dictionary) -> StringName: return entry["id"])
	assert_eq(ids.call(), [&"c", &"b", &"a"])
	design.sort_by = "name"
	assert_eq(ids.call(), [&"a", &"b", &"c"])
	design.sort_by = "unlocked_first"
	assert_eq(ids.call(), [&"b", &"c", &"a"])
	design.first_characters = [&"a"] as Array[StringName]
	design.locked_icon = "hidden"
	assert_eq(ids.call(), [&"a", &"b"])


func test_design_page_changes_and_undoes() -> void:
	var page: BFCharacterScreenPage = BFCharacterScreenPage.new()
	add_child_autofree(page)
	await _bot.frames(2)
	assert_eq(page.grid.entries.size(), 3, "example characters")
	page.change(&"details", "left")
	page.change(&"icon_shape", "square")
	await _bot.frames(2)
	assert_eq(page.grid.design.details, "left")
	page.history.undo()
	assert_eq(page.design.icon_shape, "round")
	page.reset()
	assert_eq(page.design.details, "top")
	page.history.undo()
	assert_eq(page.design.details, "left")
