@tool
class_name BFCharacterScreenPage
extends VBoxContainer
## Designs the character screen of Free Play. The preview is the real screen with example characters.

const ASPECTS: Dictionary[String, float] = {"16:9": 16.0 / 9.0, "4:3": 4.0 / 3.0, "21:9": 21.0 / 9.0, "Split 8:9": 8.0 / 9.0}

var undo_redo: EditorUndoRedoManager
var history: BFEditHistory
var design: BFCharacterScreenLook
var grid: BFCharacterGrid = BFCharacterGrid.new()

var _frame: AspectRatioContainer = AspectRatioContainer.new()
var _panel: VBoxContainer = VBoxContainer.new()
var _status: Label = BFEditorUI.label("", true)
var _suggest: BFSuggest = BFSuggest.new()


func _ready() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	history = BFEditHistory.new(undo_redo)
	history.context = BF.api.config
	design = BF.api.config.character_screen as BFCharacterScreenLook
	if design == null:
		design = BFCharacterScreenLook.new()
	add_child(BFEditorUI.row([
		BFEditorUI.button("Save", save), BFEditorUI.button("Reset to default", reset, "Ctrl+Z brings your design back"),
		BFEditorUI.option(PackedStringArray(ASPECTS.keys()), 0, func(index: int) -> void: _frame.ratio = ASPECTS.values()[index]),
	]))
	add_child(BFEditorUI.label("Players open this screen in Free Play with the button \"Choose character\" (Tab). Click an icon in the picture to select it.", true))
	var split: HSplitContainer = HSplitContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(split)
	_frame.ratio = 16.0 / 9.0
	_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_frame.custom_minimum_size = Vector2(320.0, 200.0)
	split.add_child(_frame)
	grid.is_preview = true
	grid.clip_contents = true
	_frame.add_child(grid)
	var scroll: ScrollContainer = BFEditorUI.scroll(_panel)
	scroll.custom_minimum_size.x = 420.0 * BFEditorUI.scale()
	split.add_child(scroll)
	add_child(_status)
	_suggest.extra[&"first_characters"] = func() -> PackedStringArray: return PackedStringArray(BF.api.content.get_ids(&"characters"))
	visibility_changed.connect(func() -> void:
		if is_visible_in_tree():
			refresh())
	refresh()


func refresh() -> void:
	BFEditorUI.clear(_panel)
	var panel: BFPropertyPanel = BFPropertyPanel.new()
	panel.suggest = _suggest.get_options
	_panel.add_child(panel)
	var hidden: Array[StringName] = []
	if not design.own_colors:
		hidden.append_array([&"name_color", &"text_color", &"ability_color", &"selected_color", &"border_color"])
	panel.show_object(design, hidden)
	panel.value_changed.connect(change)
	_show_preview()


func _show_preview() -> void:
	grid.look = BFHud.find_theme()
	grid.design = design
	grid.show_preview()


func change(property: StringName, value: Variant) -> void:
	history.set_value("Change %s" % String(property).capitalize(), design, property, value, refresh_soon)
	_status.text = "Not saved yet."


func refresh_soon() -> void:
	refresh.call_deferred()


func reset() -> void:
	var before: BFCharacterScreenLook = design
	var fresh: BFCharacterScreenLook = BFCharacterScreenLook.new()
	history.commit("Reset character screen", _use.bind(fresh), _use.bind(before))
	_status.text = "Not saved yet."


func _use(chosen: BFCharacterScreenLook) -> void:
	design = chosen
	refresh_soon()


func save() -> void:
	BF.api.config.character_screen = design
	if BFEditorUI.save_resource(BF.api.config, BFGameConfig.DEFAULT_PATH) == OK:
		_status.text = "Saved. The game uses this screen now."
	else:
		_status.text = "It could not be saved."
