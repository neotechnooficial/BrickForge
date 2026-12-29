@tool
class_name BFSimpleContentPage
extends BFOverridePage
## Library plus one property panel. Used for collectible types, extras and themes.

var note: String = ""
var _make_new_item: Callable

var _panel: VBoxContainer = VBoxContainer.new()
var _preview: BFEditor3DView
var _model: Node3D


func setup_simple(content_category: StringName, noun: String, with_preview: bool) -> void:
	setup_page(content_category, noun)
	add_child(BFEditorUI.row([_title, BFEditorUI.button("Save", save)]))
	if not note.is_empty():
		add_child(BFEditorUI.label(note, true))
	var split: HSplitContainer = HSplitContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(split)
	split.add_child(library)
	var right: HSplitContainer = HSplitContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.add_child(right)
	if with_preview:
		right.add_child(_make_preview())
	var scroll: ScrollContainer = BFEditorUI.scroll(_panel)
	scroll.custom_minimum_size.x = 480.0 * BFEditorUI.scale()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_child(scroll)
	add_child(_status)
	open_first()


func _make_new() -> Resource:
	return _make_new_item.call() as Resource


## Override to show something else.
func _make_preview() -> Control:
	_preview = BFEditor3DView.new()
	_preview.set_camera_button_visible(false)
	_preview.distance = 3.0
	_preview.pivot = Vector3.UP * 0.35
	_preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return _preview


func _refresh() -> void:
	BFEditorUI.clear(_panel)
	make_panel(_panel, item, [&"id"] as Array[StringName])
	if str(item.resource_path).is_empty():
		_status.text = "Built in. Save makes a version for this project."
	_show_preview()


func _show_preview() -> void:
	if _preview == null:
		return
	if _model != null:
		_model.queue_free()
	var type: BFCollectibleType = item as BFCollectibleType
	_model = BFCollectible._make_visual(type.shape, type.color)
	_preview.root.add_child(_model)
