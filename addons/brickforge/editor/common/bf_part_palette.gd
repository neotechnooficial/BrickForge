@tool
class_name BFPartPalette
extends VBoxContainer
## Searchable list of brick parts with colors, favorites and recent parts.

signal part_chosen(id: String)
signal color_chosen(code: int)

const MEMORY_PATH: String = "user://brickforge_editor.cfg"

var favorites: PackedStringArray = PackedStringArray()
var recent: PackedStringArray = PackedStringArray()
var current_color: int = 4

var _search: LineEdit = LineEdit.new()
var _category: OptionButton
var _list: ItemList = ItemList.new()
var _colors: HFlowContainer = HFlowContainer.new()
var _color_name: Label = Label.new()
var _categories: PackedStringArray = PackedStringArray()


func _ready() -> void:
	custom_minimum_size.x = 250.0 * BFEditorUI.scale()
	_load_memory()
	_search.placeholder_text = "Search parts"
	_search.clear_button_enabled = true
	_search.text_changed.connect(func(_text: String) -> void: refresh())
	add_child(_search)
	_category = BFEditorUI.option(PackedStringArray(), 0, func(_index: int) -> void: refresh())
	add_child(_category)
	_list.icon_mode = ItemList.ICON_MODE_TOP
	_list.max_columns = 0
	_list.fixed_column_width = int(74.0 * BFEditorUI.scale())
	_list.fixed_icon_size = Vector2i.ONE * int(60.0 * BFEditorUI.scale())
	_list.same_column_width = true
	_list.max_text_lines = 2
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list.allow_rmb_select = true
	_list.item_selected.connect(func(index: int) -> void: choose(str(_list.get_item_metadata(index))))
	_list.item_clicked.connect(func(index: int, _at: Vector2, button: int) -> void:
		if button == MOUSE_BUTTON_RIGHT:
			toggle_favorite(str(_list.get_item_metadata(index))))
	_list.tooltip_text = "Click to use a part. Right-click to add or remove a favorite."
	add_child(_list)
	add_child(_color_name)
	_colors.add_theme_constant_override(&"h_separation", 2)
	_colors.add_theme_constant_override(&"v_separation", 2)
	var color_scroll: ScrollContainer = BFEditorUI.scroll(_colors)
	color_scroll.size_flags_vertical = Control.SIZE_FILL
	color_scroll.custom_minimum_size.y = 120.0 * BFEditorUI.scale()
	add_child(color_scroll)
	for code: int in BFBrickColors.get_codes():
		_colors.add_child(_make_swatch(code))
	reload()
	choose_color(current_color)


func _make_swatch(code: int) -> Button:
	var swatch: Button = Button.new()
	swatch.custom_minimum_size = Vector2.ONE * 20.0 * BFEditorUI.scale()
	var finish: String = BFBrickColors.get_finish(code)
	swatch.tooltip_text = "%s%s" % [BFBrickColors.get_color_name(code), "" if finish == "solid" else " (%s)" % finish]
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = BFBrickColors.get_color(code)
	box.set_corner_radius_all(3)
	if finish != "solid":
		box.border_color = Color.WHITE
		box.set_border_width_all(1)
	for state: StringName in [&"normal", &"hover", &"pressed", &"focus"] as Array[StringName]:
		swatch.add_theme_stylebox_override(state, box)
	swatch.pressed.connect(func() -> void: choose_color(code))
	return swatch


func choose_color(code: int) -> void:
	current_color = code
	_color_name.text = "Color: " + BFBrickColors.get_color_name(code)
	color_chosen.emit(code)


func choose(id: String) -> void:
	recent.erase(id)
	recent.insert(0, id)
	recent = recent.slice(0, 24)
	_save_memory()
	part_chosen.emit(id)


func toggle_favorite(id: String) -> void:
	if not favorites.erase(id):
		favorites.append(id)
	_save_memory()
	refresh()


## Reads the catalog again, for example after an import.
func reload() -> void:
	_categories = PackedStringArray(["All", "Favorites", "Recent"])
	_categories.append_array(PackedStringArray(BFParts.get_catalog().keys()))
	_category.clear()
	for category: String in _categories:
		_category.add_item(category)
	_category.select(3 if _categories.size() > 3 else 0)
	refresh()


func refresh() -> void:
	_list.clear()
	for id: String in find(_search.text, _categories[_category.selected]):
		var index: int = _list.add_item(_get_name(id), BFParts.get_thumbnail(id))
		_list.set_item_metadata(index, id)
		_list.set_item_tooltip(index, "%s\n%s%s" % [_get_name(id), id, "\nFavorite" if id in favorites else ""])


func _get_name(id: String) -> String:
	for names: Dictionary in BFParts.get_catalog().values():
		if names.has(id):
			return names[id]
	return id


## Part ids that match. A search always looks through all categories.
func find(text: String, category: String) -> PackedStringArray:
	var result: PackedStringArray = PackedStringArray()
	var words: PackedStringArray = text.to_lower().split(" ", false)
	if words.is_empty() and category == "Favorites":
		return favorites
	if words.is_empty() and category == "Recent":
		return recent
	var catalog: Dictionary[String, Dictionary] = BFParts.get_catalog()
	for group: String in catalog:
		if words.is_empty() and category != "All" and category != group:
			continue
		for id: String in catalog[group]:
			var full: String = "%s %s %s" % [id, catalog[group][id], group]
			var fits: bool = true
			for word: String in words:
				fits = fits and full.to_lower().contains(word)
			if fits:
				result.append(id)
	return result


func _load_memory() -> void:
	var file: ConfigFile = ConfigFile.new()
	if file.load(MEMORY_PATH) == OK:
		favorites = PackedStringArray(file.get_value("parts", "favorites", []) as Array)
		recent = PackedStringArray(file.get_value("parts", "recent", []) as Array)


func _save_memory() -> void:
	var file: ConfigFile = ConfigFile.new()
	file.load(MEMORY_PATH)
	file.set_value("parts", "favorites", Array(favorites))
	file.set_value("parts", "recent", Array(recent))
	file.save(MEMORY_PATH)
