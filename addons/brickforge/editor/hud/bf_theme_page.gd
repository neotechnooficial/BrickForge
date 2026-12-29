@tool
class_name BFThemePage
extends BFSimpleContentPage
## Fonts, colors, panels and sounds of the HUD and all menus.

var canvas: BFWidgetCanvas = BFWidgetCanvas.new()


func _ready() -> void:
	note = "The theme in use is marked in the game settings. Copy a built-in theme to start your own."
	_make_new_item = func() -> Resource: return BFHudTheme.new()
	_suggest.extra[&"move_sound"] = func() -> PackedStringArray: return BFAudio.get_default().get_sound_ids()
	_suggest.extra[&"accept_sound"] = func() -> PackedStringArray: return BFAudio.get_default().get_sound_ids()
	if BFBinding.preview.is_empty():
		BFBinding.preview = BFPreviewData.make()
	setup_simple(&"hud_themes", "theme", true)
	add_child(BFEditorUI.button("Use this theme in the game", use_theme))
	move_child(get_child(-1), 1)


func _make_preview() -> Control:
	canvas.is_editable = false
	return canvas


func _show_preview() -> void:
	var widgets: Array[BFWidgetData] = [
		BFDefaultScreens.label("{game.name}", 30, 44), BFDefaultScreens.list("menu.levels", Rect2(0, 130, 700, 180)),
		BFDefaultScreens.button("Play", "", 340), BFDefaultScreens.button("Options", "", 410),
		BFWidgetData.make(&"core.panel", "Panel", BFWidgetData.Anchor.BOTTOM, Vector2(0, 30), Vector2(700, 110)),
		BFWidgetData.make(&"core.label", "Text", BFWidgetData.Anchor.BOTTOM, Vector2(0, 60), Vector2(660, 50), {&"text": "Find all minikits before the king wakes up!", &"align": "center"}),
	]
	canvas.show_widgets(widgets, item as BFHudTheme, Color(0.1, 0.16, 0.24))


func use_theme() -> void:
	if not save():
		return
	BF.api.config.hud_theme = StringName(str(item.get(&"id")))
	if BFEditorUI.save_resource(BF.api.config, BFGameConfig.DEFAULT_PATH) == OK:
		_status.text = "%s is used in the game now." % item.get(&"display_name")
