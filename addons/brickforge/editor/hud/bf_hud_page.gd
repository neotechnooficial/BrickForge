@tool
class_name BFHudPage
extends TabContainer
## HUD & Menus Creator.

var undo_redo: EditorUndoRedoManager
var layouts: BFLayoutPage = BFLayoutPage.new()
var screens: BFScreenPage = BFScreenPage.new()
var flow: BFScreenFlowPage = BFScreenFlowPage.new()
var themes: BFThemePage = BFThemePage.new()
var characters: BFCharacterScreenPage = BFCharacterScreenPage.new()


func _ready() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	for page: BFContentPage in [layouts, screens, themes] as Array[BFContentPage]:
		page.undo_redo = undo_redo
	flow.undo_redo = undo_redo
	characters.undo_redo = undo_redo
	layouts.name = "HUD"
	screens.name = "Menu screens"
	flow.name = "Screen flow"
	themes.name = "Themes"
	add_child(layouts)
	add_child(screens)
	add_child(flow)
	add_child(themes)
	characters.name = "Character screen"
	add_child(characters)
	flow.open_requested.connect(func(id: StringName) -> void:
		current_tab = 1
		screens.open_id(id))
	tab_changed.connect(func(tab: int) -> void:
		# Screens may have been saved on the other tab.
		if tab == 2 and flow.changed.is_empty():
			flow.load_screens()
		elif tab < 2:
			(layouts if tab == 0 else screens).queue_refresh())
