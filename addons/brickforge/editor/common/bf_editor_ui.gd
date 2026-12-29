@tool
class_name BFEditorUI
extends RefCounted
## Small helpers for editor pages. They also work outside the editor, so tests can open pages.


static func scale() -> float:
	return EditorInterface.get_editor_scale() if Engine.is_editor_hint() else 1.0


static func icon(name: StringName) -> Texture2D:
	if Engine.is_editor_hint() and EditorInterface.get_editor_theme().has_icon(name, &"EditorIcons"):
		return EditorInterface.get_editor_theme().get_icon(name, &"EditorIcons")
	return null


static func button(text: String, action: Callable, tooltip: String = "", icon_name: StringName = &"") -> Button:
	var result: Button = Button.new()
	result.text = text
	result.tooltip_text = tooltip
	if not icon_name.is_empty():
		result.icon = icon(icon_name)
	if action.is_valid():
		result.pressed.connect(action)
	return result


static func label(text: String, dim: bool = false) -> Label:
	var result: Label = Label.new()
	result.text = text
	if dim:
		result.modulate.a = 0.65
	return result


static func row(children: Array[Control]) -> HBoxContainer:
	var box: HBoxContainer = HBoxContainer.new()
	for child: Control in children:
		box.add_child(child)
	return box


static func heading(text: String) -> Label:
	var result: Label = label(text)
	result.theme_type_variation = &"HeaderSmall"
	return result


static func option(items: PackedStringArray, selected: int, action: Callable) -> OptionButton:
	var result: OptionButton = OptionButton.new()
	for item: String in items:
		result.add_item(item)
	if selected >= 0 and selected < items.size():
		result.select(selected)
	result.item_selected.connect(action)
	result.fit_to_longest_item = false
	return result


static func scroll(content: Control) -> ScrollContainer:
	var result: ScrollContainer = ScrollContainer.new()
	result.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	result.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	result.add_child(content)
	return result


static func clear(node: Node) -> void:
	for child: Node in node.get_children():
		node.remove_child(child)
		child.queue_free()


static func add_dialog(owner: Node, dialog: Window) -> void:
	owner.add_child(dialog)
	dialog.visibility_changed.connect(func() -> void:
		if not dialog.visible:
			dialog.queue_free())


## Asks for one line of text.
static func ask_text(owner: Node, title: String, value: String, done: Callable) -> void:
	var dialog: ConfirmationDialog = ConfirmationDialog.new()
	dialog.title = title
	var input: LineEdit = LineEdit.new()
	input.text = value
	input.custom_minimum_size.x = 320.0 * scale()
	dialog.add_child(input)
	dialog.register_text_enter(input)
	dialog.confirmed.connect(func() -> void:
		if not input.text.strip_edges().is_empty():
			done.call(input.text.strip_edges()))
	add_dialog(owner, dialog)
	dialog.popup_centered()
	input.grab_focus()
	input.select_all()


static func confirm(owner: Node, text: String, done: Callable) -> void:
	var dialog: ConfirmationDialog = ConfirmationDialog.new()
	dialog.dialog_text = text
	dialog.confirmed.connect(done)
	add_dialog(owner, dialog)
	dialog.popup_centered()


static func message(owner: Node, title: String, text: String) -> void:
	var dialog: AcceptDialog = AcceptDialog.new()
	dialog.title = title
	dialog.dialog_text = text
	add_dialog(owner, dialog)
	dialog.popup_centered()


## Opens a file dialog. [param done] gets the path.
static func ask_file(owner: Node, filters: PackedStringArray, is_save: bool, done: Callable, in_project: bool = true, folder: String = "") -> void:
	var dialog: FileDialog = FileDialog.new()
	dialog.access = FileDialog.ACCESS_RESOURCES if in_project else FileDialog.ACCESS_FILESYSTEM
	dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE if is_save else FileDialog.FILE_MODE_OPEN_FILE
	dialog.filters = filters
	if not folder.is_empty():
		dialog.current_dir = folder
	dialog.file_selected.connect(done)
	add_dialog(owner, dialog)
	dialog.popup_centered_ratio(0.6)


static func ask_folder(owner: Node, done: Callable) -> void:
	var dialog: FileDialog = FileDialog.new()
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.file_mode = FileDialog.FILE_MODE_OPEN_DIR
	dialog.dir_selected.connect(done)
	add_dialog(owner, dialog)
	dialog.popup_centered_ratio(0.6)


## Saves a resource and tells the editor about the new file.
static func save_resource(resource: Resource, path: String) -> Error:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var result: Error = ResourceSaver.save(resource, path)
	if result != OK:
		BFLog.error(&"studio", "%s could not be saved: %s" % [path, error_string(result)])
		return result
	if resource.resource_path != path:
		resource.take_over_path(path)
	if Engine.is_editor_hint():
		EditorInterface.get_resource_filesystem().update_file(path)
	return OK


static func to_id(text: String) -> String:
	var result: String = ""
	for letter: String in text.strip_edges().to_snake_case():
		if letter != "_" and (letter.is_valid_ascii_identifier() or letter.is_valid_int()):
			result += letter
		elif not result.ends_with("_"):
			result += "_"
	return result.trim_prefix("_").trim_suffix("_")
