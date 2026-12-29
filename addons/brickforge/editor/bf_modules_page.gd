@tool
class_name BFModulesPage
extends VBoxContainer
## The Module Manager: switch modules on and off, change their settings, install, share and create them.

signal modules_changed

const WARNING: String = "Modules are programs with full access to your computer. Only use modules from people you trust."

var undo_redo: EditorUndoRedoManager
var history: BFEditHistory
var packages: BFModulePackages = BFModulePackages.new()
var config_path: String = BFGameConfig.DEFAULT_PATH
var selected: BFModuleManifest

var _tree: Tree
var _config: BFGameConfig
var _details: VBoxContainer = VBoxContainer.new()
var _library: MenuButton = MenuButton.new()
var _status: Label
var _problems: Dictionary[StringName, PackedStringArray] = {}


func _ready() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	history = BFEditHistory.new(undo_redo)
	var title: Label = BFEditorUI.heading("Modules")
	title.theme_type_variation = &"HeaderLarge"
	add_child(title)
	var warning: Label = BFEditorUI.label(WARNING)
	warning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(warning)
	_library.text = "Library ▾"
	_library.flat = false
	_library.tooltip_text = "Modules you saved for all your projects"
	_library.about_to_popup.connect(_fill_library)
	_library.get_popup().index_pressed.connect(func(index: int) -> void:
		var name: String = _library.get_popup().get_item_text(index)
		if name in packages.list_library():
			ask_install(packages.inspect_zip(packages.library.path_join(name))))
	add_child(BFEditorUI.row([
		BFEditorUI.button("New module…", _ask_new, "Creates the files of a module that already works"),
		BFEditorUI.button("Install from zip…", func() -> void: BFEditorUI.ask_file(self, ["*.zip ; Module"], false, func(path: String) -> void: ask_install(packages.inspect_zip(path)), false)),
		BFEditorUI.button("Install from folder…", func() -> void: BFEditorUI.ask_folder(self, func(path: String) -> void: ask_install(packages.inspect_folder(path)))),
		_library, BFEditorUI.button("Refresh", refresh),
	]))
	var split: HSplitContainer = HSplitContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(split)
	split.add_child(_make_tree())
	var scroll: ScrollContainer = BFEditorUI.scroll(_details)
	scroll.custom_minimum_size.x = 420.0 * BFEditorUI.scale()
	split.add_child(scroll)
	_status = BFEditorUI.label("", true)
	add_child(_status)
	refresh()


func _make_tree() -> Tree:
	_tree = Tree.new()
	_tree.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tree.hide_root = true
	_tree.columns = 4
	_tree.column_titles_visible = true
	for column: int in 4:
		_tree.set_column_title(column, ["Module", "Version", "Source", "Status"][column])
		_tree.set_column_title_alignment(column, HORIZONTAL_ALIGNMENT_LEFT)
	_tree.set_column_expand_ratio(0, 3)
	_tree.set_column_expand_ratio(3, 4)
	_tree.item_edited.connect(func() -> void:
		var item: TreeItem = _tree.get_edited()
		set_module_enabled(item.get_metadata(0) as BFModuleManifest, item.is_checked(0)))
	_tree.item_selected.connect(func() -> void: show_module(_tree.get_selected().get_metadata(0) as BFModuleManifest))
	return _tree


func refresh() -> void:
	_config = BFGameConfig.load_or_default(config_path)
	# Modules of the project first: those are the ones people look for.
	var manifests: Array[BFModuleManifest] = BFModuleResolver.discover(packages.root, false)
	manifests.append_array(BFModuleResolver.discover(BFModuleResolver.BUILT_IN_ROOT, true))
	var enabled: Array[BFModuleManifest] = manifests.filter(_config.is_module_enabled)
	var resolved: BFModuleResolver = BFModuleResolver.resolve(enabled, BFApi.BF_API_VERSION)
	_problems = resolved.errors
	var chosen: StringName = selected.id if selected != null else &""
	selected = null
	_tree.clear()
	var root: TreeItem = _tree.create_item()
	for manifest: BFModuleManifest in manifests:
		var item: TreeItem = _tree.create_item(root)
		item.set_cell_mode(0, TreeItem.CELL_MODE_CHECK)
		item.set_editable(0, true)
		item.set_checked(0, _config.is_module_enabled(manifest))
		item.set_text(0, manifest.display_name if not manifest.display_name.is_empty() else String(manifest.id))
		item.set_tooltip_text(0, "%s\n%s" % [manifest.id, manifest.description])
		item.set_metadata(0, manifest)
		item.set_text(1, manifest.version)
		var lock: String = packages.get_lock_state(manifest) if not manifest.built_in else ""
		item.set_text(2, "Built-in" if manifest.built_in else ("Installed" if not lock.is_empty() else "Project"))
		var problems: PackedStringArray = _problems.get(manifest.id, manifest.errors)
		if not problems.is_empty():
			item.set_text(3, " ".join(problems))
			item.set_tooltip_text(3, "\n".join(problems))
			item.set_custom_color(3, Color("ff6a5a"))
		elif lock == "changed":
			item.set_text(3, "Files changed since it was installed")
			item.set_custom_color(3, Color("ffcc55"))
		else:
			item.set_text(3, "Ready" if manifest in resolved.order else "Off")
		if manifest.id == chosen:
			selected = manifest
			item.select(0)
	show_module(selected)


# --- Details -----------------------------------------------------------------------------------

func show_module(manifest: BFModuleManifest) -> void:
	selected = manifest
	BFEditorUI.clear(_details)
	if manifest == null:
		_details.add_child(BFEditorUI.label("Select a module to see its settings.", true))
		return
	_details.add_child(BFEditorUI.heading(manifest.display_name))
	_add_text("%s %s, by %s" % [manifest.id, manifest.version, manifest.author if not manifest.author.is_empty() else "unknown"], true)
	_add_text(manifest.description)
	if not manifest.depends.is_empty():
		_add_text("Needs: %s" % ", ".join(manifest.depends.keys()), true)
	for problem: String in _problems.get(manifest.id, manifest.errors) as PackedStringArray:
		_add_text("✘ " + problem).modulate = Color("ff6a5a")
	if not manifest.built_in:
		_details.add_child(BFEditorUI.row([
			BFEditorUI.button("Export as zip…", func() -> void: BFEditorUI.ask_file(self, ["*.zip ; Module"], true, func(path: String) -> void: _report(BFModulePackages.export_zip(manifest.folder, path), "Saved %s" % path), false)),
			BFEditorUI.button("Add to library", func() -> void: _report(packages.add_to_library(manifest), "Your other projects can install it from the library now.")),
		]))
		_show_security(manifest)
	_show_settings(manifest)
	var readme: String = manifest.folder.path_join("README.md")
	if FileAccess.file_exists(readme):
		_details.add_child(BFEditorUI.heading("Read me"))
		_add_text(FileAccess.get_file_as_string(readme).left(6000), true)


func _add_text(text: String, dim: bool = false) -> Label:
	var label: Label = BFEditorUI.label(text, dim)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_details.add_child(label)
	return label


func _show_security(manifest: BFModuleManifest) -> void:
	if packages.get_lock_state(manifest) == "changed":
		_add_text("⚠ The files are not the ones that were installed. If you did not change them, switch the module off and install it again.").modulate = Color("ffcc55")
		_details.add_child(BFEditorUI.button("I know these changes", func() -> void:
			_report(packages.accept_changes(manifest), "Accepted")
			refresh()))
	for line: String in BFModuleScanner.describe(BFModuleScanner.scan_folder(manifest.folder)):
		_add_text("⚠ " + line).modulate = Color("ffcc55")


## Settings of the project, or a copy of the defaults of the module.
func get_settings(manifest: BFModuleManifest) -> Resource:
	var own: Resource = _config.module_settings.get(manifest.id)
	if own != null or manifest.settings_schema.is_empty():
		return own
	var defaults: Resource = load(manifest.folder.path_join(manifest.settings_schema)) as Resource
	return defaults.duplicate(true) if defaults != null else null


func _show_settings(manifest: BFModuleManifest) -> void:
	var settings: Resource = get_settings(manifest) if manifest.is_valid() else null
	if settings == null:
		return
	_details.add_child(BFEditorUI.heading("Settings"))
	var panel: BFPropertyPanel = BFPropertyPanel.new()
	panel.suggest = BFSuggest.new().get_options
	_details.add_child(panel)
	panel.show_object(settings)
	panel.value_changed.connect(func(property: StringName, value: Variant) -> void: change_setting(manifest, property, value))
	if _config.module_settings.has(manifest.id):
		_details.add_child(BFEditorUI.button("Reset to defaults", func() -> void: reset_settings(manifest)))


func change_setting(manifest: BFModuleManifest, property: StringName, value: Variant) -> void:
	var before: Resource = _config.module_settings.get(manifest.id)
	var after: Resource = get_settings(manifest).duplicate(true)
	after.set(property, value)
	history.commit("Change %s" % manifest.id, _store_settings.bind(manifest.id, after), _store_settings.bind(manifest.id, before))


func reset_settings(manifest: BFModuleManifest) -> void:
	history.commit("Reset %s" % manifest.id, _store_settings.bind(manifest.id, null), _store_settings.bind(manifest.id, _config.module_settings.get(manifest.id)))


func _store_settings(id: StringName, settings: Resource) -> void:
	if settings == null:
		_config.module_settings.erase(id)
	else:
		_config.module_settings[id] = settings
	_save_config()


func _save_config() -> void:
	var result: Error = BFEditorUI.save_resource(_config, config_path)
	_status.text = "Saved" if result == OK else "The game settings could not be saved: %s" % error_string(result)
	# Deferred: the control that was clicked is still working.
	refresh.call_deferred()
	modules_changed.emit.call_deferred()


## Switches a module on or off. Can be undone.
func set_module_enabled(manifest: BFModuleManifest, enabled: bool) -> void:
	# Built-in modules are stored when off, project modules when on.
	var property: StringName = &"disabled_modules" if manifest.built_in else &"enabled_modules"
	var before: Array[StringName] = (_config.get(property) as Array[StringName]).duplicate()
	var after: Array[StringName] = before.duplicate()
	after.erase(manifest.id)
	if enabled != manifest.built_in:
		after.append(manifest.id)
	history.commit("%s module %s" % ["Enable" if enabled else "Disable", manifest.id], _store.bind(property, after), _store.bind(property, before))


func _store(property: StringName, ids: Array[StringName]) -> void:
	_config.set(property, ids)
	_save_config()


# --- Install and create ------------------------------------------------------------------------

func _report(error: String, success: String) -> void:
	_status.text = "✘ " + error if not error.is_empty() else "✔ " + success


## The text people must read before they install.
static func describe_package(package: BFModulePackages.Package) -> String:
	var lines: PackedStringArray = PackedStringArray([
		"%s %s" % [package.manifest.display_name, package.manifest.version], "Id: %s" % package.manifest.id, "Author: %s" % (package.manifest.author if not package.manifest.author.is_empty() else "unknown"),
		"From: %s" % package.source, package.manifest.description, "",
	])
	if not package.replaces.is_empty():
		lines.append("Replaces version %s. The old files are kept in the backup folder." % package.replaces)
	lines.append(WARNING)
	lines.append("")
	if package.findings.is_empty():
		lines.append("The scan found nothing unusual. A module can hide things from the scan.")
	else:
		lines.append("The scan found parts that can affect your computer:")
		for line: String in BFModuleScanner.describe(package.findings):
			lines.append("  ⚠ " + line)
	lines.append("")
	lines.append("SHA-256: %s" % package.sha256)
	lines.append("The module stays off until you switch it on.")
	return "\n".join(lines)


func ask_install(package: BFModulePackages.Package) -> void:
	if not package.error.is_empty():
		BFEditorUI.message(self, "This module cannot be installed", package.error)
		return
	var dialog: ConfirmationDialog = ConfirmationDialog.new()
	dialog.title = "Install a module?"
	dialog.ok_button_text = "I trust the author, install"
	var text: Label = BFEditorUI.label(describe_package(package))
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size.x = 620.0 * BFEditorUI.scale()
	dialog.add_child(text)
	dialog.confirmed.connect(func() -> void: install(package))
	BFEditorUI.add_dialog(self, dialog)
	dialog.popup_centered()
	dialog.get_cancel_button().grab_focus()


func install(package: BFModulePackages.Package) -> void:
	# A new version from somebody else must be switched on again by hand.
	var was_enabled: bool = package.manifest.id in _config.enabled_modules
	var error: String = packages.install(package)
	_report(error, "%s is installed. Switch it on in the list." % package.manifest.display_name)
	if error.is_empty() and was_enabled:
		_config.enabled_modules.erase(package.manifest.id)
		BFEditorUI.save_resource(_config, config_path)
	_scan_files()
	refresh()


func _scan_files() -> void:
	if Engine.is_editor_hint():
		EditorInterface.get_resource_filesystem().scan()


func _fill_library() -> void:
	var popup: PopupMenu = _library.get_popup()
	popup.clear()
	for name: String in packages.list_library():
		popup.add_item(name)
	if popup.item_count == 0:
		popup.add_item("Empty. Select a module and press Add to library.")
		popup.set_item_disabled(0, true)


func _ask_new() -> void:
	var dialog: ConfirmationDialog = ConfirmationDialog.new()
	dialog.title = "New module"
	dialog.ok_button_text = "Create"
	var author: LineEdit = LineEdit.new()
	author.placeholder_text = "Your name or nickname"
	var title: LineEdit = LineEdit.new()
	title.placeholder_text = "Name, such as Double Trouble"
	var id: Label = BFEditorUI.label("", true)
	var widget: CheckBox = CheckBox.new()
	widget.text = "With a HUD widget"
	var editor: CheckBox = CheckBox.new()
	editor.text = "With an editor part"
	var box: VBoxContainer = VBoxContainer.new()
	box.custom_minimum_size.x = 360.0 * BFEditorUI.scale()
	for control: Control in [author, title, id, widget, editor] as Array[Control]:
		box.add_child(control)
	dialog.add_child(box)
	var update: Callable = func(_text: String) -> void: id.text = "Folder: modules/%s" % BFModuleWizard.make_id(author.text, title.text)
	author.text_changed.connect(update)
	title.text_changed.connect(update)
	dialog.confirmed.connect(func() -> void:
		var options: PackedStringArray = PackedStringArray()
		if widget.button_pressed:
			options.append("widget")
		if editor.button_pressed:
			options.append("editor")
		create_module(author.text, title.text, options))
	BFEditorUI.add_dialog(self, dialog)
	dialog.popup_centered()
	author.grab_focus()


func create_module(author: String, display_name: String, options: PackedStringArray) -> void:
	_report(BFModuleWizard.create(author, display_name, options, packages.root), "Created modules/%s. Switch it on, then open module.gd." % BFModuleWizard.make_id(author, display_name))
	_scan_files()
	refresh()
