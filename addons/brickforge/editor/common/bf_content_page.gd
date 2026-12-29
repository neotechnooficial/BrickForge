@tool
class_name BFContentPage
extends VBoxContainer
## Base of editor pages that show a library on the left and edit one resource per file.

var undo_redo: EditorUndoRedoManager
var history: BFEditHistory
var library: BFLibraryList
var category: StringName
var folder: String
## The resource being edited. Needs "id" and "display_name".
var item: Resource

var _title: Label
var _status: Label
var _is_changed: bool = false
var _suggest: BFSuggest = BFSuggest.new()
var _is_refreshing: bool = false


## Shows another resource in the page.
func _show_item() -> void:
	pass


## Updates everything after a change.
func _refresh() -> void:
	pass


func _make_new() -> Resource:
	return null


func setup_page(content_category: StringName, noun: String, picture: Callable = Callable()) -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	category = content_category
	folder = BF.api.config.content_root.path_join(BFContent.FOLDERS[category])
	history = BFEditHistory.new(undo_redo)
	history.changed.connect(func() -> void: _is_changed = true)
	library = BFLibraryList.new(category, noun, picture)
	library.chosen.connect(func(id: StringName) -> void: _leave_item(func() -> void: open_id(id)))
	library.create_requested.connect(func(text: String) -> void: _leave_item(func() -> void: create(text)))
	library.copy_requested.connect(func(id: StringName, text: String) -> void: _leave_item(func() -> void: copy_from(id, text)))
	library.delete_requested.connect(delete)
	_title = BFEditorUI.heading("")
	_title.custom_minimum_size.x = 170.0 * BFEditorUI.scale()
	_status = BFEditorUI.label("", true)
	_status.clip_text = true


## Opens the first file, or something new.
func open_first() -> void:
	var ids: Array[StringName] = BF.api.content.get_ids(category)
	if ids.is_empty():
		open(_make_new())
	else:
		open_id(ids[0])


func open_id(id: StringName) -> void:
	open(BF.api.content.get_item(category, id))


func open(resource: Resource) -> void:
	item = resource
	history.context = item
	_is_changed = false
	library.select(StringName(str(item.get(&"id"))))
	_show_item()
	refresh()


func refresh() -> void:
	_title.text = str(item.get(&"display_name")) + (" *" if is_changed() else "")
	_refresh()


## Rebuilds the panels once, after the current input is finished.
func queue_refresh() -> void:
	if _is_refreshing:
		return
	_is_refreshing = true
	_do_refresh.call_deferred()


func _do_refresh() -> void:
	_is_refreshing = false
	refresh()


func change(object: Object, property: StringName, value: Variant) -> void:
	history.set_value("Change %s" % String(property).capitalize(), object, property, value, queue_refresh)


func is_changed() -> bool:
	return _is_changed


func _leave_item(next: Callable) -> void:
	if item != null and is_changed():
		var dialog: ConfirmationDialog = ConfirmationDialog.new()
		dialog.dialog_text = "'%s' has changes that are not saved." % item.get(&"display_name")
		dialog.ok_button_text = "Save"
		dialog.add_button("Don't save", true, "skip")
		dialog.confirmed.connect(func() -> void:
			if save():
				next.call())
		dialog.custom_action.connect(func(_action: StringName) -> void:
			dialog.hide()
			next.call())
		BFEditorUI.add_dialog(self, dialog)
		dialog.popup_centered()
	else:
		next.call()


func make_id(text: String) -> StringName:
	var base: String = BFEditorUI.to_id(text)
	if base.is_empty():
		base = String(category).trim_suffix("s")
	var id: String = base
	var number: int = 2
	while BF.api.content.has_item(category, StringName(id)):
		id = "%s_%d" % [base, number]
		number += 1
	return StringName(id)


func create(display_name: String) -> void:
	var made: Resource = _make_new()
	made.set(&"id", make_id(display_name))
	made.set(&"display_name", display_name)
	open(made)
	save()


func copy_from(id: StringName, display_name: String) -> void:
	var made: Resource = BF.api.content.get_item(category, id).duplicate(true)
	made.set(&"id", make_id(display_name))
	made.set(&"display_name", display_name)
	open(made)
	save()


func get_path_of(resource: Resource) -> String:
	return resource.resource_path if not resource.resource_path.is_empty() else "%s/%s.tres" % [folder, resource.get(&"id")]


func save() -> bool:
	if str(item.get(&"id")).is_empty():
		BFEditorUI.ask_text(self, "Name", str(item.get(&"display_name")), func(text: String) -> void:
			item.set(&"id", make_id(text))
			item.set(&"display_name", text)
			save())
		return false
	if BFEditorUI.save_resource(item, get_path_of(item)) != OK:
		_status.text = "The file could not be written."
		return false
	_is_changed = false
	if not BF.api.content.has_item(category, StringName(str(item.get(&"id")))):
		if BFEditorHost.instance != null:
			BFEditorHost.instance.refresh_content()
		else:
			BF.api.content.add(category, item)
	_status.text = "Saved %s" % item.resource_path
	library.refresh()
	library.select(StringName(str(item.get(&"id"))))
	refresh()
	return true


func delete(id: StringName) -> void:
	var path: String = BF.api.content.get_item(category, id).resource_path
	if FileAccess.file_exists(path):
		OS.move_to_trash(ProjectSettings.globalize_path(path))
	BF.api.content.remove(category, id)
	if Engine.is_editor_hint():
		EditorInterface.get_resource_filesystem().update_file(path)
	library.refresh()
	open_first()


func make_panel(parent: Node, object: Object, hidden: Array[StringName] = [], only: Array[StringName] = []) -> BFPropertyPanel:
	var panel: BFPropertyPanel = BFPropertyPanel.new()
	panel.suggest = _suggest.get_options
	var skip: Array[StringName] = hidden.duplicate()
	if not only.is_empty():
		for property: Dictionary in BFPropertyPanel.list_properties(object):
			var name: StringName = property["name"]
			if name not in only and not int(property["usage"]) & PROPERTY_USAGE_GROUP:
				skip.append(name)
	parent.add_child(panel)
	panel.show_object(object, skip, only.is_empty())
	panel.value_changed.connect(func(property: StringName, value: Variant) -> void: change(object, property, value))
	return panel


## Starts the test course with what is being edited.
func try_out(options: Dictionary) -> void:
	var result: Error = BFPlaytest.prepare_course(item, options)
	if result != OK:
		BFEditorUI.message(self, "Try", "The test could not be prepared: %s" % error_string(result))
	elif Engine.is_editor_hint():
		EditorInterface.play_custom_scene(BFPlaytest.SCENE)
