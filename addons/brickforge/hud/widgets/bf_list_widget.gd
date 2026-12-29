@tool
class_name BFListWidget
extends BFWidget
## Buttons for every entry of a list, such as "menu.levels". Scrolls when needed.
## Entries: {"text", "detail", "action", "disabled", "icon", "color"}.

## Data path of the entries.
@export var items: String = "menu.levels"
@export_range(1, 12) var columns: int = 1
@export_range(16.0, 200.0) var row_height: float = 48.0
@export_range(6, 120) var font_size: int = 20
@export var empty_text: String = "Nothing here yet"

var value: int = 0
var _hash: int = 0
var _scroll: ScrollContainer = ScrollContainer.new()
var _grid: GridContainer = GridContainer.new()


func _build() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	_scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scroll.follow_focus = true
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	_grid.columns = columns
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_grid)
	_fill()


func _refresh(_delta: float) -> void:
	_fill()


func _fill() -> void:
	var entries: Variant = BFBinding.read(items, player_index)
	var list: Array = entries if entries is Array else []
	if hash(list) == _hash and _grid.get_child_count() > 0:
		return
	_hash = hash(list)
	value = list.size()
	var focus: Control = get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	var focus_index: int = focus.get_index() if focus != null and focus.get_parent() == _grid else -1
	for child: Node in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()
	if list.is_empty():
		var note: Label = Label.new()
		note.text = tr(empty_text)
		_grid.add_child(note)
	for entry: Dictionary in list:
		_grid.add_child(_make_button(entry))
	if focus_index >= 0 and focus_index < _grid.get_child_count():
		var again: Control = _grid.get_child(focus_index)
		if again.focus_mode == Control.FOCUS_ALL:
			again.grab_focus()


func _make_button(entry: Dictionary) -> Button:
	var button: Button = Button.new()
	var detail: String = str(entry.get("detail", ""))
	button.text = tr(str(entry.get("text", "")))
	if not detail.is_empty() and columns <= 2:
		var side: Label = Label.new()
		side.text = tr(detail)
		side.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 14)
		side.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		side.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		side.mouse_filter = Control.MOUSE_FILTER_IGNORE
		side.add_theme_font_size_override(&"font_size", font_size)
		button.add_child(side)
	elif not detail.is_empty():
		button.text += "   " + tr(detail)
	button.icon = entry.get("icon") as Texture2D
	button.add_theme_constant_override(&"icon_max_width", int(row_height * 1.1))
	button.disabled = entry.get("disabled", false)
	button.focus_mode = Control.FOCUS_NONE if button.disabled else Control.FOCUS_ALL
	button.custom_minimum_size.y = row_height
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT if columns <= 2 else HORIZONTAL_ALIGNMENT_CENTER
	button.clip_text = true
	button.add_theme_font_size_override(&"font_size", font_size)
	if entry.has("color"):
		button.add_theme_color_override(&"font_color", entry["color"] as Color if entry["color"] != Color.WHITE else look.button_text_color)
	var action: String = str(entry.get("action", ""))
	button.pressed.connect(func() -> void:
		BFMenus.get_default().play_accept_sound()
		BFMenus.get_default().run_action(action))
	button.mouse_entered.connect(func() -> void:
		if not button.disabled:
			button.grab_focus())
	button.focus_entered.connect(func() -> void:
		BFMenus.get_default().values["focus"] = entry.get("info", "")
		BFMenus.get_default().play_move_sound())
	return button
