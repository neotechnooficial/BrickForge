@tool
class_name BFAssetsPage
extends TabContainer
## Browse brick parts, and import pictures, sounds, models and fonts.

var files: BFAssetFiles
var selected: String = ""
var selected_part: String = "3001"

var _palette: BFPartPalette = BFPartPalette.new()
var _part_view: BFEditor3DView = BFEditor3DView.new()
var _part_info: Label = BFEditorUI.label("")
var _list: ItemList = ItemList.new()
var _search: LineEdit = LineEdit.new()
var _kind: OptionButton
var _details: VBoxContainer = VBoxContainer.new()
var _status: Label = BFEditorUI.label("", true)
var _sound: AudioStreamPlayer = AudioStreamPlayer.new()


func _ready() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	files = BFAssetFiles.new(BF.api.config.content_root)
	_make_parts()
	_make_files()
	refresh()


func _make_parts() -> void:
	var split: HSplitContainer = HSplitContainer.new()
	split.name = "Bricks"
	add_child(split)
	split.add_child(_palette)
	var box: VBoxContainer = VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.add_child(box)
	_part_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(_part_view)
	box.add_child(_part_info)
	_palette.part_chosen.connect(show_part)
	_palette.color_chosen.connect(func(_code: int) -> void: show_part(selected_part))


func show_part(id: String) -> void:
	var part: BFPart = BFParts.get_part(id)
	if part == null:
		return
	selected_part = id
	BFEditorUI.clear(_part_view.root)
	var bricks: BFBrickSet = BFBrickSet.new()
	bricks.add(id, _palette.current_color, Transform3D(Basis.IDENTITY, Vector3.UP * -part.body.position.y))
	_part_view.root.add_child(BFBrickBaker.make_node(bricks))
	_part_view.focus_on(AABB(Vector3(part.body.position.x, 0.0, part.body.position.z), part.body.size))
	_part_info.text = "%s — %s\n%s, %d triangles\nAuthor: %s, %s" % [part.id, part.display_name, part.category, part.triangles, part.author, part.license]


# --- Files -------------------------------------------------------------------------------------

func _make_files() -> void:
	var box: VBoxContainer = VBoxContainer.new()
	box.name = "Pictures, Sounds & Models"
	add_child(box)
	_search.placeholder_text = "Search files"
	_search.custom_minimum_size.x = 200.0 * BFEditorUI.scale()
	_search.text_changed.connect(func(_text: String) -> void: refresh())
	_kind = BFEditorUI.option(PackedStringArray(["Everything"] + Array(BFAssetFiles.KINDS.keys())), 0, func(_index: int) -> void: refresh())
	box.add_child(BFEditorUI.row([BFEditorUI.button("Import file…", _ask_import, "Copies a file from your computer into the project"), _search, _kind]))
	var split: HSplitContainer = HSplitContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(split)
	_list.custom_minimum_size.x = 340.0 * BFEditorUI.scale()
	_list.item_selected.connect(func(index: int) -> void: show_file(str(_list.get_item_metadata(index))))
	split.add_child(_list)
	var scroll: ScrollContainer = BFEditorUI.scroll(_details)
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.add_child(scroll)
	box.add_child(_status)
	add_child(_sound, false, Node.INTERNAL_MODE_BACK)


func refresh() -> void:
	_list.clear()
	var kind: String = _kind.get_item_text(_kind.selected)
	for path: String in files.list():
		if (_kind.selected == 0 or BFAssetFiles.get_kind(path) == kind) and (_search.text.is_empty() or path.get_file().containsn(_search.text)):
			var index: int = _list.add_item(path.get_file())
			_list.set_item_metadata(index, path)
			_list.set_item_tooltip(index, path)
			if path == selected:
				_list.select(index)
	if _list.item_count == 0:
		_status.text = "There are no files yet. Import a picture, a sound or a model."
	show_file(selected if FileAccess.file_exists(selected) else "")


func _ask_import() -> void:
	BFEditorUI.ask_file(self, BFAssetFiles.get_filters(), false, import_file, false)


func import_file(from: String) -> void:
	var problems: PackedStringArray = PackedStringArray()
	var path: String = files.import_file(from, problems)
	if path.is_empty():
		BFEditorUI.message(self, "Import", "\n".join(problems))
		return
	selected = path
	if Engine.is_editor_hint():
		EditorInterface.get_resource_filesystem().scan()
	_status.text = "Imported %s. Write down who made it." % path
	refresh()


func show_file(path: String) -> void:
	selected = path
	_sound.stop()
	BFEditorUI.clear(_details)
	if path.is_empty():
		_details.add_child(BFEditorUI.label("Choose a file on the left.", true))
		return
	_details.add_child(BFEditorUI.heading(path.get_file()))
	_details.add_child(BFEditorUI.label("%s\n%s" % [path, String.humanize_size(FileAccess.get_file_as_bytes(path).size())], true))
	_add_preview(path)
	var credit: Dictionary = files.read_credits().get(path, {})
	var author: LineEdit = _add_field("Made by", str(credit.get("author", "")))
	var license: LineEdit = _add_field("License", str(credit.get("license", "")))
	_details.add_child(BFEditorUI.button("Save credit", func() -> void: save_credit(author.text, license.text), "The credits screen of the game shows it"))
	var users: PackedStringArray = files.find_users(path)
	_details.add_child(BFEditorUI.label("Used by:\n%s" % "\n".join(users) if not users.is_empty() else "Nothing uses this file yet.", true))
	_details.add_child(BFEditorUI.button("Move to trash", func() -> void: _ask_delete(users.size())))


func _add_field(title: String, value: String) -> LineEdit:
	var field: LineEdit = LineEdit.new()
	field.text = value
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var label: Label = BFEditorUI.label(title)
	label.custom_minimum_size.x = 90.0 * BFEditorUI.scale()
	_details.add_child(BFEditorUI.row([label, field]))
	return field


func _add_preview(path: String) -> void:
	# New files can be loaded after the editor has imported them.
	var resource: Resource = load(path) if ResourceLoader.exists(path) else null
	if resource is Texture2D:
		var picture: TextureRect = TextureRect.new()
		picture.texture = resource
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.custom_minimum_size = Vector2(0.0, 260.0) * BFEditorUI.scale()
		_details.add_child(picture)
		_details.add_child(BFEditorUI.label("%d × %d pixels" % [(resource as Texture2D).get_width(), (resource as Texture2D).get_height()], true))
	elif resource is AudioStream:
		_sound.stream = resource
		_details.add_child(BFEditorUI.row([BFEditorUI.button("▶ Play", func() -> void: _sound.play()), BFEditorUI.button("Stop", _sound.stop), BFEditorUI.label("%.1f seconds" % (resource as AudioStream).get_length(), true)]))
	elif resource is PackedScene:
		var view: BFEditor3DView = BFEditor3DView.new()
		view.set_camera_button_visible(false)
		view.custom_minimum_size.y = 300.0 * BFEditorUI.scale()
		view.root.add_child((resource as PackedScene).instantiate())
		_details.add_child(view)
	elif resource is Font:
		var sample: Label = Label.new()
		sample.text = "Brick heroes 0123"
		sample.add_theme_font_override(&"font", resource as Font)
		sample.add_theme_font_size_override(&"font_size", int(36.0 * BFEditorUI.scale()))
		_details.add_child(sample)
	else:
		_details.add_child(BFEditorUI.label("Godot is still importing this file. Click it again in a moment.", true))


func save_credit(author: String, license: String) -> void:
	_status.text = "Saved." if files.set_credit(selected, author.strip_edges(), license.strip_edges()) == OK else "The credits could not be saved."


func _ask_delete(users: int) -> void:
	var text: String = "Move '%s' to the trash?" % selected.get_file()
	if users > 0:
		text += "\n%d files still use it." % users
	BFEditorUI.confirm(self, text, func() -> void:
		OS.move_to_trash(ProjectSettings.globalize_path(selected))
		files.set_credit(selected, "", "")
		if Engine.is_editor_hint():
			EditorInterface.get_resource_filesystem().scan()
		selected = ""
		refresh())
