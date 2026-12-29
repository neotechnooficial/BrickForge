@tool
class_name BFPaintBar
extends HFlowContainer
## Tools, color and width of a [BFPaintBrush].

const TOOLS: Array[Array] = [
	["✎ Pen", BFPaintBrush.Tool.PEN, "Draw freely"],
	["╱ Line", BFPaintBrush.Tool.LINE, "Drag a straight line"],
	["⌫ Eraser", BFPaintBrush.Tool.ERASER, "Removes paint. Ready-made prints stay"],
	["▨ Bucket", BFPaintBrush.Tool.BUCKET, "Fills an area up to the next color or edge"],
	["⊙ Pick", BFPaintBrush.Tool.PICK, "Takes a color from the model"],
]

var brush: BFPaintBrush
var _buttons: Dictionary[BFPaintBrush.Tool, Button] = {}
var _picker: ColorPickerButton = ColorPickerButton.new()
var _mirror: CheckBox = CheckBox.new()


## [param none_text] is the button for no tool, empty hides it.
func _init(paint_brush: BFPaintBrush, none_text: String = "", none_tooltip: String = "") -> void:
	brush = paint_brush
	var entries: Array[Array] = TOOLS.duplicate()
	if not none_text.is_empty():
		entries.push_front([none_text, BFPaintBrush.Tool.NONE, none_tooltip])
	for entry: Array in entries:
		var button: Button = BFEditorUI.button(str(entry[0]), brush.set_tool.bind(entry[1]), str(entry[2]))
		button.toggle_mode = true
		_buttons[entry[1] as BFPaintBrush.Tool] = button
		add_child(button)
	_picker.custom_minimum_size = Vector2(40.0, 24.0) * BFEditorUI.scale()
	_picker.tooltip_text = "Color"
	_picker.color_changed.connect(func(color: Color) -> void: brush.color = color)
	add_child(_picker)
	var width: HSlider = HSlider.new()
	width.min_value = 0.005
	width.max_value = 0.3
	width.step = 0.005
	width.exp_edit = true
	width.value = brush.width
	width.tooltip_text = "Width of the lines"
	width.custom_minimum_size.x = 90.0 * BFEditorUI.scale()
	width.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	width.value_changed.connect(func(value: float) -> void: brush.width = value)
	add_child(width)
	_mirror.text = "Mirror"
	_mirror.tooltip_text = "Paints both sides at once"
	_mirror.toggled.connect(func(on: bool) -> void: brush.mirror = on)
	add_child(_mirror)
	brush.settings_changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	for tool: BFPaintBrush.Tool in _buttons:
		_buttons[tool].set_pressed_no_signal(tool == brush.tool)
	_picker.color = brush.color
	_mirror.set_pressed_no_signal(brush.mirror)
