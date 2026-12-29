@tool
class_name BFStoryPage
extends TabContainer
## Story map, cutscenes and translations.

signal level_requested(id: StringName)

var undo_redo: EditorUndoRedoManager
var map: BFStoryMap = BFStoryMap.new()
var cutscenes: BFCutscenePage = BFCutscenePage.new()
var languages: BFLanguagePage = BFLanguagePage.new()


func _ready() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	map.undo_redo = undo_redo
	map.name = "Story map"
	map.level_requested.connect(func(id: StringName) -> void: level_requested.emit(id))
	add_child(map)
	cutscenes.undo_redo = undo_redo
	cutscenes.name = "Cutscenes"
	add_child(cutscenes)
	languages.name = "Languages"
	add_child(languages)
	tab_changed.connect(func(tab: int) -> void:
		if tab == 0:
			map.refresh())
