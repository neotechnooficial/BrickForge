@tool
class_name BFObjectPalette
extends VBoxContainer
## Everything that can be placed: gameplay objects of all modules, and the props of the project.

signal type_chosen(type: BFObjectType)
signal prop_chosen(prop: BFPropData)
signal prop_edit_requested(path: String)

var _search: LineEdit = LineEdit.new()
var _tree: Tree = Tree.new()


func _ready() -> void:
	custom_minimum_size.x = 220.0 * BFEditorUI.scale()
	_search.placeholder_text = "Search objects and props"
	_search.clear_button_enabled = true
	_search.text_changed.connect(func(_text: String) -> void: refresh())
	add_child(_search)
	_tree.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tree.hide_root = true
	_tree.item_selected.connect(_on_selected)
	_tree.item_activated.connect(_on_activated)
	add_child(_tree)
	add_child(BFEditorUI.label("Double-click a prop to edit it", true))
	refresh()


func refresh() -> void:
	_tree.clear()
	if BF.api == null:
		return
	var root: TreeItem = _tree.create_item()
	var filter: String = _search.text.to_lower()
	var groups: Dictionary[String, Array] = {}
	for id: StringName in BF.api.content.get_ids(&"props"):
		var prop: BFPropData = BF.api.content.get_item(&"props", id) as BFPropData
		var folder: String = "Props · %s" % (prop.category if not prop.category.is_empty() else "Other")
		_collect(groups, folder, prop.display_name, prop, filter)
	for id: StringName in BF.api.registry.get_ids(&"object_types"):
		var type: BFObjectType = BF.api.objects.get_type(id)
		_collect(groups, type.group, type.display_name, type, filter)
	var names: Array[String] = groups.keys()
	names.sort()
	for group: String in names:
		var folder: TreeItem = _tree.create_item(root)
		folder.set_text(0, group)
		folder.set_selectable(0, false)
		folder.collapsed = filter.is_empty() and not group.begins_with("Props")
		var entries: Array = groups[group]
		entries.sort_custom(func(a: Array, b: Array) -> bool: return str(a[0]) < str(b[0]))
		for entry: Array in entries:
			var item: TreeItem = _tree.create_item(folder)
			item.set_text(0, str(entry[0]))
			item.set_metadata(0, entry[1])
			if entry[1] is BFPropData:
				item.set_icon(0, BFPropThumbnail.get_texture(entry[1] as BFPropData))
				item.set_icon_max_width(0, 40)
			elif entry[1] is BFObjectType:
				item.set_tooltip_text(0, get_summary((entry[1] as BFObjectType).source))


static func _collect(groups: Dictionary[String, Array], group: String, title: String, data: Variant, filter: String) -> void:
	if not filter.is_empty() and not title.to_lower().contains(filter) and not group.to_lower().contains(filter):
		return
	if not groups.has(group):
		groups[group] = []
	groups[group].append([title, data])


## The description at the top of a script.
static func get_summary(script: GDScript) -> String:
	for line: String in script.source_code.split("\n", true, 12):
		if line.begins_with("## "):
			return line.trim_prefix("## ")
	return ""


func _on_selected() -> void:
	var data: Variant = _tree.get_selected().get_metadata(0)
	if data is BFObjectType:
		type_chosen.emit(data as BFObjectType)
	elif data is BFPropData:
		prop_chosen.emit(data as BFPropData)


func _on_activated() -> void:
	var data: Variant = _tree.get_selected().get_metadata(0)
	if data is BFPropData:
		prop_edit_requested.emit((data as BFPropData).resource_path)


func clear_choice() -> void:
	_tree.deselect_all()
