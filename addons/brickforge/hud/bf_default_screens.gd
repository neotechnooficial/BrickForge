@tool
class_name BFDefaultScreens
extends RefCounted
## Built-in menu screens. The Menu Creator copies them into the project as templates.


static func make_all() -> Array[BFScreenData]:
	return [_title(), _save_select(), _level_select(), _pause(), _results(), _shop(), _extras(), _codes(), _collection(), _workshop(), _workshop_edit(), _options(), _controls(&"controls_keyboard", "keyboard"), _controls(&"controls_gamepad", "gamepad"), _credits(), _loading()]


static func screen(id: StringName, widgets: Array[BFWidgetData], first_focus: String = "") -> BFScreenData:
	var result: BFScreenData = BFScreenData.new()
	result.id = id
	result.display_name = String(id).capitalize()
	result.widgets = widgets
	result.first_focus = first_focus
	return result


static func label(text: String, y: float, font_size: int, name: String = "Heading") -> BFWidgetData:
	return BFWidgetData.make(&"core.label", name, BFWidgetData.Anchor.TOP, Vector2(0, y), Vector2(900, font_size * 1.6), {
		&"text": text, &"font_size": font_size, &"align": "center",
	})


static func button(text: String, action: String, y: float) -> BFWidgetData:
	return BFWidgetData.make(&"core.button", text, BFWidgetData.Anchor.TOP, Vector2(0, y), Vector2(320, 54), {&"text": text, &"action": action})


static func list(items: String, rect: Rect2, columns: int = 1) -> BFWidgetData:
	return BFWidgetData.make(&"core.list", "List", BFWidgetData.Anchor.TOP, rect.position, rect.size, {&"items": items, &"columns": columns})


static func side_button(text: String, action: String, y: float) -> BFWidgetData:
	var result: BFWidgetData = button(text, action, y)
	result.offset.x = 390.0
	result.size.x = 240.0
	return result


static func _title() -> BFScreenData:
	var heading: BFWidgetData = label("{game.name}", 90, 60)
	var result: BFScreenData = screen(&"title", [
		heading, button("Play", "goto:save_select", 290), button("Options", "goto:options", 354), button("Credits", "goto:credits", 418), button("Quit", "quit", 482),
	], "Play")
	result.background = Color(0.04, 0.06, 0.12, 0.25)
	result.back_action = ""
	result.transition = "bricks"
	return result


static func _save_select() -> BFScreenData:
	return screen(&"save_select", [
		label("Choose a save", 60, 40), list("menu.slots", Rect2(0, 160, 560, 300)), button("Back", "back", 520),
	], "List")


static func _level_select() -> BFScreenData:
	var result: BFScreenData = screen(&"level_select", [
		label("Levels", 40, 40), list("menu.levels", Rect2(-150, 120, 760, 400)), button("Back", "back", 560),
		side_button("Shop", "goto:shop", 120), side_button("Extras", "goto:extras", 184), side_button("Collection", "goto:collection", 248),
		side_button("Workshop", "goto:workshop", 312), side_button("Codes", "goto:codes", 376),
		label("Studs: {game.studs|number}   {collectibles[core.gold_brick].plural}: {game.gold_bricks}", 92, 18, "Wallet"),
	], "List")
	result.back_action = "back"
	return result


static func _pause() -> BFScreenData:
	var drop_out: BFWidgetData = button("Drop out", "leave_player", 486)
	drop_out.visible_if = "menu.values[can_leave]"
	var result: BFScreenData = screen(&"pause", [
		label("Paused", 110, 48), button("Resume", "back", 230), button("Extras", "goto:extras", 294), button("Options", "goto:options", 358), button("Leave", "leave_level", 422), drop_out,
	], "Resume")
	result.pauses_game = true
	return result


static func _results() -> BFScreenData:
	var result: BFScreenData = screen(&"results", [
		label("{menu.values[result].name}", 50, 44), label("Level complete!", 116, 26, "Subtitle"),
		label("Studs: {menu.values[result].studs|number} / {menu.values[result].stud_target|number}", 190, 26, "Studs"),
		label("{collectibles[core.minikit].plural}: {menu.values[result].minikits} / {menu.values[result].minikit_total}", 236, 26, "Minikits"),
		label("{collectibles[core.gold_brick].plural}: +{menu.values[result].gold_bricks}", 282, 26, "Gold"),
		label("{menu.values[result].unlocked_text}", 328, 24, "Unlocked"),
		label("{menu.values[result].challenge_text}", 364, 22, "Challenges"),
		button("Continue", "continue", 470),
	], "Continue")
	result.back_action = ""
	result.pauses_game = true
	result.transition = "bricks"
	return result


static func _shop() -> BFScreenData:
	var tabs: BFWidgetData = list("shop.tabs", Rect2(0, 120, 900, 60), 5)
	tabs.name = "Tabs"
	var all: BFWidgetData = button("Buy all", "buy_all", 560)
	all.offset.x = -180.0
	all.visible_if = "shop.can_buy_all"
	var back: BFWidgetData = button("Back", "back", 560)
	back.offset.x = 180.0
	var goods: BFWidgetData = list("shop.items", Rect2(0, 190, 900, 310))
	goods.properties[&"row_height"] = 58.0
	var result: BFScreenData = screen(&"shop", [
		label("Shop", 24, 40), label("Studs: {game.studs|number}", 88, 20, "Wallet"), tabs, goods,
		label("{menu.values[focus]}", 512, 18, "Info"), all, back,
	], "Tabs")
	result.pauses_game = true
	return result


static func _extras() -> BFScreenData:
	var result: BFScreenData = screen(&"extras", [
		label("Extras", 40, 40), list("extras.list", Rect2(0, 120, 900, 370), 2), label("{menu.values[focus]}", 506, 20, "Info"), button("Back", "back", 560),
	], "List")
	result.pauses_game = true
	return result


static func _codes() -> BFScreenData:
	var keypad: BFWidgetData = BFWidgetData.make(&"core.keypad", "Keypad", BFWidgetData.Anchor.TOP, Vector2(0, 220), Vector2(640, 230), {})
	var enter: BFWidgetData = button("Enter", "code_enter", 480)
	enter.offset.x = -170.0
	var delete: BFWidgetData = button("Delete", "code_delete", 480)
	delete.offset.x = 170.0
	var result: BFScreenData = screen(&"codes", [
		label("Codes", 40, 40), label("{codes.text}", 116, 36, "Code"), label("{codes.message}", 178, 20, "Message"),
		keypad, enter, delete, button("Back", "back", 560),
	], "Keypad")
	result.pauses_game = true
	return result


static func _collection() -> BFScreenData:
	var levels: BFWidgetData = list("collection.levels", Rect2(240, 160, 440, 370))
	levels.name = "Levels"
	var result: BFScreenData = screen(&"collection", [
		label("Collection", 40, 40), label("{collection.percent|percent}", 100, 30, "Percent"),
		list("collection.parts", Rect2(-240, 160, 440, 370)), levels, button("Back", "back", 560),
	], "Back")
	result.pauses_game = true
	return result


static func _workshop() -> BFScreenData:
	var result: BFScreenData = screen(&"workshop", [
		label("Character Workshop", 60, 40), list("workshop.slots", Rect2(0, 160, 560, 300)), button("Back", "back", 520),
	], "List")
	result.pauses_game = true
	return result


static func _workshop_edit() -> BFScreenData:
	var picture: BFWidgetData = BFWidgetData.make(&"core.image", "Picture", BFWidgetData.Anchor.TOP, Vector2(270, 140), Vector2(300, 300), {})
	picture.bindings[&"texture"] = "workshop.picture"
	picture.visible_if = "workshop.name"
	var save: BFWidgetData = button("Save", "workshop_save", 560)
	save.offset.x = -180.0
	var back: BFWidgetData = button("Cancel", "back", 560)
	back.offset.x = 180.0
	var result: BFScreenData = screen(&"workshop_edit", [
		label("{workshop.name}", 50, 38), picture, list("workshop.parts", Rect2(-190, 140, 520, 330)), button("Another name", "workshop_name", 490), save, back,
	], "List")
	result.pauses_game = true
	return result


static func _options() -> BFScreenData:
	var widgets: Array[BFWidgetData] = [label("Options", 24, 40)]
	var rows: Array[Array] = [
		[&"core.toggle", "fullscreen", "Full screen"], [&"core.toggle", "vsync", "Vertical sync"], [&"core.choice", "shadows", "Shadows"],
		[&"core.toggle", "antialiasing", "Smooth edges"], [&"core.slider", "render_scale", "Resolution"], [&"core.slider", "hud_scale", "HUD size"],
		[&"core.slider", "volume", "Volume"], [&"core.slider", "music", "Music"], [&"core.slider", "effects", "Effects"],
		[&"core.slider", "voices", "Voices"], [&"core.toggle", "subtitles", "Subtitles"], [&"core.choice", "language", "Language"],
	]
	for index: int in rows.size():
		@warning_ignore("integer_division")
		var place: Vector2 = Vector2(-240.0 + 480.0 * (index / 6), 104.0 + (index % 6) * 56.0)
		var row: BFWidgetData = BFWidgetData.make(rows[index][0] as StringName, str(rows[index][2]), BFWidgetData.Anchor.TOP, place, Vector2(460, 48), {
			&"option": rows[index][1], &"text": rows[index][2],
		})
		if rows[index][1] == "render_scale":
			row.properties[&"minimum"] = 0.5
		elif rows[index][1] == "hud_scale":
			row.properties[&"minimum"] = 0.7
			row.properties[&"maximum"] = 1.3
		widgets.append(row)
	widgets.append(BFWidgetData.make(&"core.slider", "Shaking", BFWidgetData.Anchor.TOP, Vector2(-240, 440), Vector2(460, 48), {&"option": "camera_shake", &"text": "Camera shake"}))
	var keys: BFWidgetData = button("Keyboard", "goto:controls_keyboard", 440)
	keys.offset.x = 122.0
	keys.size.x = 224.0
	var pad: BFWidgetData = button("Gamepad", "goto:controls_gamepad", 440)
	pad.offset.x = 358.0
	pad.size.x = 224.0
	widgets.append_array([keys, pad, button("Back", "back", 560)])
	var result: BFScreenData = screen(&"options", widgets, "Full screen")
	result.pauses_game = true
	result.background = Color(0.04, 0.06, 0.12, 0.85)
	return result


static func _controls(id: StringName, device: String) -> BFScreenData:
	var table: BFWidgetData = BFWidgetData.make(&"core.controls", "Controls", BFWidgetData.Anchor.TOP, Vector2(0, 130), Vector2(820, 360), {&"device": device})
	var reset: BFWidgetData = button("Reset", "reset_controls", 560)
	reset.offset.x = -180.0
	var back: BFWidgetData = button("Back", "back", 560)
	back.offset.x = 180.0
	var result: BFScreenData = screen(id, [
		label(device.capitalize(), 40, 40), label("Choose a line, then press the new key or button.", 96, 18, "Help"), table, reset, back,
	], "Controls")
	result.pauses_game = true
	result.background = Color(0.04, 0.06, 0.12, 0.85)
	return result


static func _credits() -> BFScreenData:
	var result: BFScreenData = screen(&"credits", [
		BFWidgetData.make(&"core.scroll_text", "Text", BFWidgetData.Anchor.TOP, Vector2(0, 30), Vector2(860, 510)), button("Back", "back", 565),
	], "Back")
	result.background = Color(0.03, 0.04, 0.08, 0.92)
	return result


static func _loading() -> BFScreenData:
	var bar: BFWidgetData = BFWidgetData.make(&"core.bar", "Progress", BFWidgetData.Anchor.BOTTOM, Vector2(0, 70), Vector2(560, 24))
	bar.bindings[&"value"] = "loading.progress"
	var heading: BFWidgetData = BFWidgetData.make(&"core.label", "Heading", BFWidgetData.Anchor.BOTTOM, Vector2(0, 104), Vector2(560, 50), {&"text": "Building bricks…", &"font_size": 28, &"align": "center"})
	var result: BFScreenData = screen(&"loading", [heading, bar])
	result.background = Color(0.07, 0.08, 0.13)
	result.back_action = ""
	return result
