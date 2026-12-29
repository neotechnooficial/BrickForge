@tool
class_name BFLibraryList
extends VBoxContainer
## List of all content of one kind, with buttons to create, copy and delete.

signal chosen(id: StringName)
signal create_requested(display_name: String)
signal copy_requested(id: StringName, display_name: String)
signal delete_requested(id: StringName)

var category: StringName
## What one entry is called, such as "character".
var noun: String
## Called as picture(item: Resource) -> Texture2D.
var picture: Callable

var _search: LineEdit = LineEdit.new()
var _list: ItemList = ItemList.new()
var _current: StringName


func _init(content_category: StringName, name_of_entry: String, get_picture: Callable = Callable()) -> void:
	category = content_category
	noun = name_of_entry
	picture = get_picture


func _ready() -> void:
	custom_minimum_size.x = 200.0 * BFEditorUI.scale()
	add_child(BFEditorUI.row([
		BFEditorUI.button("New…", func() -> void: BFEditorUI.ask_text(self, "Name of the %s" % noun, "", create_requested.emit)),
		BFEditorUI.button("Copy…", _on_copy, "Start from the selected %s" % noun),
		BFEditorUI.button("Delete", _on_delete),
	]))
	_search.placeholder_text = "Search"
	_search.clear_button_enabled = true
	_search.text_changed.connect(func(_text: String) -> void: refresh())
	add_child(_search)
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list.fixed_icon_size = Vector2i.ONE * int(44.0 * BFEditorUI.scale())
	_list.item_selected.connect(func(index: int) -> void: chosen.emit(StringName(str(_list.get_item_metadata(index)))))
	add_child(_list)
	refresh()


func refresh() -> void:
	_list.clear()
	if BF.api == null:
		return
	var entries: Array[Array] = []
	for id: StringName in BF.api.content.get_ids(category):
		var item: Resource = BF.api.content.get_item(category, id)
		var title: String = str(item.get(&"display_name"))
		var group: String = str(item.get(&"group")) if item.get(&"group") != null else ""
		if _search.text.is_empty() or (title + " " + group + " " + id).to_lower().contains(_search.text.to_lower()):
			entries.append([group, title, id, item])
	entries.sort_custom(func(a: Array, b: Array) -> bool: return str(a[0]) + str(a[1]) < str(b[0]) + str(b[1]))
	for entry: Array in entries:
		var index: int = _list.add_item(str(entry[1]), picture.call(entry[3]) as Texture2D if picture.is_valid() else null)
		_list.set_item_metadata(index, entry[2])
		_list.set_item_tooltip(index, "%s\n%s" % [entry[2], entry[0]])
		if entry[2] == _current:
			_list.select(index)


func select(id: StringName) -> void:
	_current = id
	for index: int in _list.item_count:
		if _list.get_item_metadata(index) == id:
			_list.select(index)
			return
	_list.deselect_all()


func _on_copy() -> void:
	if not _current.is_empty():
		var item: Resource = BF.api.content.get_item(category, _current)
		if item != null:
			BFEditorUI.ask_text(self, "Name of the copy", "%s 2" % item.get(&"display_name"), func(text: String) -> void: copy_requested.emit(_current, text))


func _on_delete() -> void:
	if BF.api.content.has_item(category, _current):
		BFEditorUI.confirm(self, "Delete the %s '%s'? The file goes to the recycle bin." % [noun, _current], func() -> void: delete_requested.emit(_current))
