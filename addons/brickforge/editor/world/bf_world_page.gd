@tool
class_name BFWorldPage
extends TabContainer
## Hubs and open worlds, their map, side quests and the rules of traveling.

var undo_redo: EditorUndoRedoManager
var editor: BFWorldEditor = BFWorldEditor.new()
var map: BFWorldMap = BFWorldMap.new()
var quests: BFQuestPage = BFQuestPage.new()
var settings: BFWorldSettings

var _rules: VBoxContainer = VBoxContainer.new()
var _worlds: BFTravelBoard = BFTravelBoard.new()


func _ready() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	editor.undo_redo = undo_redo
	editor.name = "Build"
	add_child(editor)
	var map_box: VBoxContainer = VBoxContainer.new()
	map_box.name = "Map"
	map_box.add_child(BFEditorUI.label("Squares are loaded together; the number counts objects. The circle is the view distance. Double-click a place to go there.", true))
	map_box.add_child(map)
	add_child(map_box)
	map.place_chosen.connect(func(point: Vector3) -> void:
		editor.view.pivot = point
		editor.view.update_camera()
		current_tab = 0)
	quests.undo_redo = undo_redo
	quests.name = "Side quests"
	add_child(quests)
	_worlds.name = "Travel map"
	_worlds.undo_redo = undo_redo
	add_child(_worlds)
	_rules.name = "Rules"
	add_child(_rules)
	settings = BFWorldSettings.get_current()
	_rules.add_child(BFEditorUI.heading("How players move between levels"))
	_rules.add_child(BFEditorUI.label("With a start world, a new game begins there and players return to it after every level.\nWithout one, the game uses the level menu.", true))
	var panel: BFPropertyPanel = BFPropertyPanel.new()
	panel.suggest = BFSuggest.new().get_options
	_rules.add_child(panel)
	panel.show_object(settings)
	panel.value_changed.connect(func(property: StringName, value: Variant) -> void:
		settings.set(property, value)
		save_settings())
	tab_changed.connect(_on_tab_changed)


func _on_tab_changed(tab: int) -> void:
	match tab:
		1:
			map.show_level(editor.level, (editor.definition as BFWorldDef).view_distance, editor.view.pivot)
		2:
			quests.queue_refresh()
		3:
			_worlds.refresh()


func save_settings(path: String = BFGameConfig.DEFAULT_PATH) -> Error:
	BF.api.config.module_settings[&"core.world"] = settings
	return BFEditorUI.save_resource(BF.api.config, path)
