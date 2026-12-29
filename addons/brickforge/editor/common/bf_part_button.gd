@tool
class_name BFPartButton
extends HBoxContainer
## Chooses a brick part from pictures, for example a hat.

signal part_chosen(id: String)

var categories: PackedStringArray
var current: String

var _button: Button = Button.new()


func _init(part: String, part_categories: PackedStringArray) -> void:
	current = part
	categories = part_categories
	_button.text = BFPartButton.get_part_name(part) if not part.is_empty() else "None"
	_button.icon = BFParts.get_thumbnail(part) if not part.is_empty() else null
	_button.expand_icon = true
	_button.clip_text = true
	_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_button.custom_minimum_size.y = 34.0 * BFEditorUI.scale()
	_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_button.pressed.connect(open_list)
	add_child(_button)
	if not part.is_empty():
		add_child(BFEditorUI.button("×", func() -> void: part_chosen.emit(""), "Remove"))


static func get_part_name(id: String) -> String:
	for names: Dictionary in BFParts.get_catalog().values():
		if names.has(id):
			return str(names[id]).trim_prefix("Minifig ").trim_prefix("Animal ")
	return id


func open_list() -> void:
	var popup: PopupPanel = PopupPanel.new()
	var list: ItemList = ItemList.new()
	list.icon_mode = ItemList.ICON_MODE_TOP
	list.max_columns = 0
	list.fixed_column_width = int(84.0 * BFEditorUI.scale())
	list.fixed_icon_size = Vector2i.ONE * int(64.0 * BFEditorUI.scale())
	list.same_column_width = true
	list.max_text_lines = 2
	list.custom_minimum_size = Vector2(460.0, 420.0) * BFEditorUI.scale()
	for category: String in categories:
		for id: String in BFParts.get_catalog().get(category, {}) as Dictionary:
			var index: int = list.add_item(get_part_name(id), BFParts.get_thumbnail(id))
			list.set_item_metadata(index, id)
	list.item_selected.connect(func(index: int) -> void:
		popup.hide()
		part_chosen.emit(str(list.get_item_metadata(index))))
	popup.add_child(list)
	BFEditorUI.add_dialog(self, popup)
	popup.popup_centered()
