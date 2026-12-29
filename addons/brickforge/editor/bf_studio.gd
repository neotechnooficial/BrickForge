@tool
class_name BFStudio
extends HSplitContainer
## The BrickForge workspace: navigation on the left, one page on the right.

const PAGES: PackedStringArray = [
	"Project",
	"Levels",
	"Props",
	"Characters",
	"Vehicles",
	"Enemies & Bosses",
	"World",
	"Story",
	"Collectibles & Economy",
	"HUD & Menus",
	"Logic",
	"Modules",
	"Assets",
	"Test & Export",
]

var undo_redo: EditorUndoRedoManager
var logic_debugger: BFLogicDebugger

var host: BFEditorHost = BFEditorHost.new()

var _content: MarginContainer
var _navigation: ItemList
## Title -> page.
var _pages: Dictionary[String, Control] = {}
var _titles: PackedStringArray = PackedStringArray()
var _current: String = "Project"


func _ready() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(host)
	host.boot()
	_navigation = ItemList.new()
	_navigation.custom_minimum_size.x = 180.0 * EditorInterface.get_editor_scale()
	_navigation.item_selected.connect(func(index: int) -> void: show_page(_titles[index]))
	add_child(_navigation)
	_content = MarginContainer.new()
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var margin: int = int(16.0 * EditorInterface.get_editor_scale())
	for side: StringName in [&"margin_left", &"margin_top", &"margin_right", &"margin_bottom"]:
		_content.add_theme_constant_override(side, margin)
	add_child(_content)
	_fill_navigation()
	show_page("Project")


func _fill_navigation() -> void:
	_navigation.clear()
	_titles.clear()
	_titles.append_array(PAGES)
	for extension: BFEditorExtension in host.extensions:
		for title: String in extension.pages:
			_titles.append(title)
	for title: String in _titles:
		_navigation.add_item(title)


## Loads the modules again, for example after one was switched on. Open pages are created anew.
func reload_modules() -> void:
	for title: String in _pages.keys():
		if title != "Modules":
			_pages[title].queue_free()
			_pages.erase(title)
	host.boot()
	_fill_navigation()
	_navigation.select(_titles.find(_current))


## Pages stay alive after the first visit, so undo still works from another page.
func show_page(title: String) -> Control:
	_current = title
	if not _pages.has(title):
		_pages[title] = _create_page(title)
		_content.add_child(_pages[title])
	for other: String in _pages:
		_pages[other].visible = other == title
	_navigation.select(_titles.find(title))
	return _pages[title]


func _create_page(title: String) -> Control:
	match title:
		"Project":
			var project: BFProjectPage = BFProjectPage.new()
			project.undo_redo = undo_redo
			return project
		"Levels":
			var levels: BFLevelPage = BFLevelPage.new()
			levels.undo_redo = undo_redo
			levels.prop_edit_requested.connect(func(path: String) -> void: (show_page("Props") as BFPropPage).load_file(path))
			levels.logic_requested.connect(func(level: BFLevelData, name: String) -> void: (show_page("Logic") as BFLogicPage).open_level(level, name))
			return levels
		"Props":
			var props: BFPropPage = BFPropPage.new()
			props.undo_redo = undo_redo
			props.saved.connect(func(prop: BFPropData) -> void:
				if _pages.has("Levels"):
					(_pages["Levels"] as BFLevelPage).on_prop_saved(prop))
			return props
		"Characters":
			var characters: BFCharacterPage = BFCharacterPage.new()
			characters.undo_redo = undo_redo
			return characters
		"Vehicles":
			var vehicles: BFVehiclePage = BFVehiclePage.new()
			vehicles.undo_redo = undo_redo
			return vehicles
		"Enemies & Bosses":
			var fighters: BFFightersPage = BFFightersPage.new()
			fighters.undo_redo = undo_redo
			return fighters
		"Collectibles & Economy":
			var economy: BFEconomyPage = BFEconomyPage.new()
			economy.undo_redo = undo_redo
			return economy
		"World":
			var world: BFWorldPage = BFWorldPage.new()
			world.undo_redo = undo_redo
			world.editor.logic_requested.connect(func(level: BFLevelData, name: String) -> void: (show_page("Logic") as BFLogicPage).open_level(level, name))
			world.editor.prop_edit_requested.connect(func(path: String) -> void: (show_page("Props") as BFPropPage).load_file(path))
			return world
		"Story":
			var story: BFStoryPage = BFStoryPage.new()
			story.undo_redo = undo_redo
			story.level_requested.connect(func(id: StringName) -> void: (show_page("Levels") as BFLevelPage).open_level(BF.api.content.get_item(&"levels", id) as BFLevelDef))
			return story
		"Test & Export":
			return BFExportPage.new()
		"HUD & Menus":
			var hud: BFHudPage = BFHudPage.new()
			hud.undo_redo = undo_redo
			return hud
		"Logic":
			var logic: BFLogicPage = BFLogicPage.new()
			logic.undo_redo = undo_redo
			logic.debugger = logic_debugger
			return logic
		"Assets":
			return BFAssetsPage.new()
		"Modules":
			var page: BFModulesPage = BFModulesPage.new()
			page.undo_redo = undo_redo
			page.modules_changed.connect(reload_modules)
			return page
	for extension: BFEditorExtension in host.extensions:
		if extension.pages.has(title):
			return extension.pages[title].call() as Control
	return Control.new()
