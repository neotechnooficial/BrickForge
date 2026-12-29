@tool
class_name BFPropertyPanel
extends VBoxContainer
## Builds input fields for any list of properties. Values are never changed in place:
## the panel reports a new value and the owner stores it with undo.

signal value_changed(property: StringName, value: Variant)

## Suggestions for text fields, called as suggest(property: StringName) -> PackedStringArray.
var suggest: Callable
## Class name -> function returning [[label, function that makes a new resource], ...].
static var resource_choices: Dictionary[StringName, Callable] = {}
## Exact values. Only games that count health in numbers show them.
const POINT_FIELDS: Array[StringName] = [&"health_points", &"melee_points", &"damage_points", &"ram_points"]
static var _docs: Dictionary[Script, Dictionary] = {}

var _rebuild: Callable


## Shows the exported properties of an object.
func show_object(object: Object, hidden: Array[StringName] = [], with_headings: bool = true) -> void:
	var properties: Array[Dictionary] = list_properties(object)
	if not with_headings:
		properties = properties.filter(func(property: Dictionary) -> bool: return not int(property["usage"]) & PROPERTY_USAGE_GROUP)
	show_properties(properties, object.get, hidden, get_docs(object.get_script() as Script))


## [param read] is called as read(name) for the current value.
func show_properties(properties: Array[Dictionary], read: Callable, hidden: Array[StringName] = [], docs: Dictionary = {}) -> void:
	_rebuild = show_properties.bind(properties, read, hidden, docs)
	BFEditorUI.clear(self)
	# A heading without fields is not shown.
	var heading: String = ""
	for property: Dictionary in properties:
		var id: StringName = property["name"]
		if int(property["usage"]) & (PROPERTY_USAGE_GROUP | PROPERTY_USAGE_SUBGROUP | PROPERTY_USAGE_CATEGORY):
			heading = "" if String(id).ends_with(".gd") else String(id)
			continue
		if id in hidden or (id in POINT_FIELDS and BF.api != null and BF.api.config.health_style != "numbers"):
			continue
		if not heading.is_empty():
			add_child(BFEditorUI.heading(heading))
			heading = ""
		_add_field(property, read.call(id), docs.get(String(id), ""))


## Reads the values again.
func refresh() -> void:
	if _rebuild.is_valid():
		_rebuild.call()


static func list_properties(object: Object) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for property: Dictionary in object.get_property_list():
		var usage: int = property["usage"]
		if usage & PROPERTY_USAGE_GROUP and not str(property["name"]) in ["Resource", ""] and not result.is_empty():
			result.append(property)
		elif usage & PROPERTY_USAGE_EDITOR and usage & PROPERTY_USAGE_SCRIPT_VARIABLE and not str(property["name"]).begins_with("_"):
			result.append(property)
	return result


## Property -> text of its "##" comment.
static func get_docs(script: Script) -> Dictionary:
	if script == null:
		return {}
	if _docs.has(script):
		return _docs[script]
	var result: Dictionary = get_docs(script.get_base_script()).duplicate()
	var pending: PackedStringArray = PackedStringArray()
	for line: String in script.source_code.split("\n"):
		var text: String = line.strip_edges()
		if text.begins_with("##"):
			pending.append(text.trim_prefix("##").strip_edges())
		elif text.begins_with("@export_group"):
			pending.clear()
		else:
			var at: int = text.find("var ")
			if at >= 0 and text.begins_with("@export") and not pending.is_empty():
				result[text.substr(at + 4).get_slice(":", 0).strip_edges()] = " ".join(pending)
			if not text.begins_with("@"):
				pending.clear()
	_docs[script] = result
	return result


func _add_field(property: Dictionary, value: Variant, doc: String) -> void:
	var id: StringName = property["name"]
	var report: Callable = func(new_value: Variant) -> void: value_changed.emit(id, new_value)
	var field: Control = make_field(property, value, report)
	var is_block: bool = field is VBoxContainer
	var title: Label = Label.new()
	title.text = String(id).capitalize()
	title.tooltip_text = doc
	title.mouse_filter = Control.MOUSE_FILTER_STOP
	title.clip_text = not is_block
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if is_block:
		add_child(title)
		var margin: MarginContainer = MarginContainer.new()
		margin.add_theme_constant_override(&"margin_left", int(12.0 * BFEditorUI.scale()))
		margin.add_child(field)
		add_child(margin)
		return
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.size_flags_stretch_ratio = 0.7
	add_child(BFEditorUI.row([title, field]))


## Creates the input for one value. [param report] gets every new value.
func make_field(property: Dictionary, value: Variant, report: Callable) -> Control:
	var hint: int = property.get("hint", PROPERTY_HINT_NONE)
	var hint_text: String = property.get("hint_string", "")
	match int(property["type"]):
		TYPE_BOOL:
			var check: CheckBox = CheckBox.new()
			check.button_pressed = value == true
			check.toggled.connect(report)
			return check
		TYPE_INT, TYPE_FLOAT:
			if hint == PROPERTY_HINT_ENUM:
				return _enum_field(hint_text, value, report, true)
			return _number(property, float(str(value)) if value != null else 0.0, func(number: float) -> void:
				report.call(roundi(number) if int(property["type"]) == TYPE_INT else number))
		TYPE_STRING, TYPE_STRING_NAME, TYPE_NODE_PATH:
			if hint == PROPERTY_HINT_ENUM:
				return _enum_field(hint_text, value, report, false)
			return _text_field(property, str(value) if value != null else "", report)
		TYPE_VECTOR2, TYPE_VECTOR3, TYPE_VECTOR2I:
			return _vector_field(value, report)
		TYPE_COLOR:
			var picker: ColorPickerButton = ColorPickerButton.new()
			picker.color = value if value is Color else Color.WHITE
			picker.custom_minimum_size.y = 26.0
			picker.popup_closed.connect(func() -> void:
				if picker.color != value:
					report.call(picker.color))
			return picker
		TYPE_OBJECT:
			return _resource_field(hint_text, value as Resource, report)
		TYPE_ARRAY:
			return _array_field(property, value as Array, report)
		TYPE_DICTIONARY:
			return _dictionary_field(property, value as Dictionary, report)
		TYPE_PACKED_STRING_ARRAY, TYPE_PACKED_INT32_ARRAY, TYPE_PACKED_FLOAT32_ARRAY, TYPE_PACKED_VECTOR3_ARRAY, TYPE_PACKED_VECTOR2_ARRAY:
			return _packed_field(property, value, report)
		TYPE_NIL:
			# Values without a fixed type.
			if value != null and typeof(value) != TYPE_NIL:
				return make_field({"name": property["name"], "type": typeof(value)}, value, report)
	return BFEditorUI.label(str(value), true)


func _number(property: Dictionary, value: float, report: Callable) -> SpinBox:
	var box: SpinBox = SpinBox.new()
	var is_int: bool = int(property["type"]) == TYPE_INT
	box.min_value = -100000.0
	box.max_value = 100000000.0 if is_int else 100000.0
	box.step = 1.0 if is_int else 0.01
	if int(property.get("hint", 0)) == PROPERTY_HINT_RANGE:
		var parts: PackedStringArray = str(property["hint_string"]).split(",")
		if parts.size() >= 2:
			box.min_value = parts[0].to_float()
			box.max_value = parts[1].to_float()
		if parts.size() >= 3 and parts[2].is_valid_float():
			box.step = parts[2].to_float()
	box.set_value_no_signal(value)
	box.value_changed.connect(report)
	return box


func _enum_field(hint_text: String, value: Variant, report: Callable, is_number: bool) -> OptionButton:
	var names: PackedStringArray = PackedStringArray()
	var values: Array = []
	for entry: String in hint_text.split(","):
		names.append(entry.get_slice(":", 0).capitalize())
		if is_number:
			values.append(entry.get_slice(":", 1).to_int() if entry.contains(":") else values.size())
		else:
			values.append(entry)
	var current: int = values.find(value if is_number else str(value))
	return BFEditorUI.option(names, current, func(index: int) -> void: report.call(values[index]))


func _text_field(property: Dictionary, value: String, report: Callable) -> Control:
	var is_name: bool = int(property["type"]) == TYPE_STRING_NAME
	var send: Callable = func(text: String) -> void:
		if text != value:
			report.call(StringName(text) if is_name else text)
	if int(property.get("hint", 0)) == PROPERTY_HINT_MULTILINE_TEXT:
		var area: TextEdit = TextEdit.new()
		area.text = value
		area.custom_minimum_size.y = 70.0 * BFEditorUI.scale()
		area.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
		area.focus_exited.connect(func() -> void: send.call(area.text))
		return area
	var input: LineEdit = LineEdit.new()
	input.text = value
	input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	input.text_submitted.connect(send)
	input.focus_exited.connect(func() -> void: send.call(input.text))
	var box: HBoxContainer = BFEditorUI.row([input])
	var options: PackedStringArray = suggest.call(StringName(str(property["name"]))) if suggest.is_valid() else PackedStringArray()
	if not options.is_empty():
		box.add_child(_suggestion_menu(options, func(text: String) -> void: report.call(StringName(text) if is_name else text)))
	if int(property.get("hint", 0)) == PROPERTY_HINT_FILE:
		var filters: PackedStringArray = str(property["hint_string"]).split(",", false)
		box.add_child(BFEditorUI.button("…", func() -> void: BFEditorUI.ask_file(self, filters, false, func(path: String) -> void: report.call(path)), "Choose a file"))
	return box


func _suggestion_menu(options: PackedStringArray, choose: Callable) -> MenuButton:
	var menu: MenuButton = MenuButton.new()
	menu.text = "▾"
	menu.tooltip_text = "Choose"
	for option: String in options:
		menu.get_popup().add_item(option.get_file().get_basename() if option.begins_with("res://") else option)
	menu.get_popup().index_pressed.connect(func(index: int) -> void: choose.call(options[index]))
	return menu


func _vector_field(value: Variant, report: Callable) -> HBoxContainer:
	var box: HBoxContainer = HBoxContainer.new()
	var count: int = 3 if value is Vector3 else 2
	for axis: int in count:
		var spin: SpinBox = SpinBox.new()
		spin.step = 1.0 if value is Vector2i else 0.01
		spin.min_value = -10000.0
		spin.max_value = 10000.0
		spin.prefix = ["x", "y", "z"][axis]
		spin.set_value_no_signal(value[axis] as float)
		spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		spin.custom_minimum_size.x = 50.0
		spin.value_changed.connect(func(number: float) -> void:
			var changed: Variant = value
			changed[axis] = number
			value = changed
			report.call(changed))
		box.add_child(spin)
	return box


static func _new_of(type_name: String) -> Resource:
	for entry: Dictionary in ProjectSettings.get_global_class_list():
		if str(entry["class"]) == type_name:
			return (load(str(entry["path"])) as GDScript).new() as Resource
	return null


func _resource_field(type_name: String, value: Resource, report: Callable) -> Control:
	var is_ours: bool = type_name.begins_with("BF") or (value != null and value.get_script() != null)
	if not is_ours:
		var input: LineEdit = LineEdit.new()
		input.text = value.resource_path if value != null else ""
		input.editable = false
		input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var filters: PackedStringArray = PackedStringArray(["*.png,*.svg,*.jpg,*.webp ; Images"]) if type_name == "Texture2D" else PackedStringArray()
		if type_name == "Font":
			filters = ["*.ttf,*.otf,*.woff,*.woff2,*.fnt ; Fonts"]
		if type_name == "PackedScene":
			filters = ["*.tscn,*.glb,*.gltf ; Scenes"]
		var pick: Button = BFEditorUI.button("…", func() -> void: BFEditorUI.ask_file(self, filters, false, func(path: String) -> void: report.call(load(path))), "Choose a file")
		return BFEditorUI.row([input, pick, BFEditorUI.button("×", func() -> void: report.call(null), "Clear")])
	var block: VBoxContainer = VBoxContainer.new()
	if value == null:
		block.add_child(_add_menu(type_name, "Create", report))
		return block
	block.add_child(_sub_panel(value, report))
	return block


## Fields of a resource inside another one. Every change makes a copy.
func _sub_panel(value: Resource, report: Callable) -> BFPropertyPanel:
	var panel: BFPropertyPanel = BFPropertyPanel.new()
	panel.suggest = suggest
	panel.show_object(value)
	var latest: Array[Resource] = [value]
	panel.value_changed.connect(func(property: StringName, new_value: Variant) -> void:
		var copy: Resource = latest[0].duplicate(false)
		copy.set(property, new_value)
		latest[0] = copy
		report.call(copy))
	return panel


func _add_menu(type_name: String, text: String, report: Callable) -> Control:
	var choices: Array = resource_choices[StringName(type_name)].call() if resource_choices.has(StringName(type_name)) else []
	if choices.is_empty():
		return BFEditorUI.button(text, func() -> void: report.call(_new_of(type_name)))
	var menu: MenuButton = MenuButton.new()
	menu.text = text + " ▾"
	menu.flat = false
	for choice: Array in choices:
		menu.get_popup().add_item(str(choice[0]))
	menu.get_popup().index_pressed.connect(func(index: int) -> void: report.call((choices[index][1] as Callable).call()))
	return menu


## Typed arrays carry "type/hint:class" as their hint.
static func _element_info(property: Dictionary) -> Dictionary:
	var text: String = property.get("hint_string", "")
	var result: Dictionary = {"name": property["name"], "type": TYPE_NIL, "hint": 0, "hint_string": ""}
	if text.is_empty():
		return result
	var head: String = text.get_slice(":", 0)
	if head.get_slice("/", 0).is_valid_int():
		result["type"] = head.get_slice("/", 0).to_int()
		result["hint"] = head.get_slice("/", 1).to_int() if head.contains("/") else 0
		result["hint_string"] = text.substr(head.length() + 1)
	else:
		# Type names, such as "StringName" or "BFAbility".
		result["type"] = {"String": TYPE_STRING, "StringName": TYPE_STRING_NAME, "int": TYPE_INT, "float": TYPE_FLOAT, "bool": TYPE_BOOL, "Vector3": TYPE_VECTOR3, "Color": TYPE_COLOR}.get(text, TYPE_OBJECT)
		result["hint_string"] = text
	return result


static func _empty_value(type: int) -> Variant:
	return type_convert(null, type) if type not in [TYPE_NIL, TYPE_OBJECT] else null


func _array_field(property: Dictionary, value: Array, report: Callable) -> VBoxContainer:
	var info: Dictionary = _element_info(property)
	var block: VBoxContainer = VBoxContainer.new()
	var send: Callable = func(change: Callable) -> void:
		var copy: Array = value.duplicate(false)
		change.call(copy)
		report.call(copy)
	for index: int in value.size():
		var item: Variant = value[index]
		var replace: Callable = func(new_item: Variant) -> void:
			send.call(func(list: Array) -> void: list[index] = new_item)
		var remove: Button = BFEditorUI.button("×", func() -> void: send.call(func(list: Array) -> void: list.remove_at(index)), "Remove")
		if item is Resource:
			var up: Button = BFEditorUI.button("↑", func() -> void: send.call(func(list: Array) -> void:
				if index > 0:
					list[index] = list[index - 1]
					list[index - 1] = item), "Move up")
			var title: Label = BFEditorUI.label(_describe(item as Resource, index))
			title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			block.add_child(BFEditorUI.row([title, up, remove]))
			block.add_child(_sub_panel(item as Resource, replace))
			block.add_child(HSeparator.new())
		else:
			var field: Control = make_field(info, item, replace)
			field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			block.add_child(BFEditorUI.row([field, remove]))
	var add: Callable = func(new_item: Variant) -> void: send.call(func(list: Array) -> void: list.append(new_item))
	if int(info["type"]) == TYPE_OBJECT:
		block.add_child(_add_menu(str(info["hint_string"]), "Add", add))
		return block
	var options: PackedStringArray = suggest.call(StringName(str(property["name"]))) if suggest.is_valid() else PackedStringArray()
	var tools: HBoxContainer = BFEditorUI.row([BFEditorUI.button("Add", func() -> void: add.call(_empty_value(int(info["type"]))))])
	if not options.is_empty():
		tools.add_child(_suggestion_menu(options, func(text: String) -> void:
			var item: Variant = StringName(text) if int(info["type"]) == TYPE_STRING_NAME else text
			if item not in value:
				add.call(item)))
	block.add_child(tools)
	return block


static func _describe(item: Resource, index: int) -> String:
	if item != null and item.has_method(&"get_title"):
		return str(item.call(&"get_title"))
	for property: StringName in [&"display_name", &"title", &"name", &"id", &"text", &"type", &"kind"] as Array[StringName]:
		var text: Variant = item.get(property)
		if text != null and not str(text).is_empty():
			return "%d. %s" % [index + 1, text]
	return "%d." % (index + 1)


func _dictionary_field(property: Dictionary, value: Dictionary, report: Callable) -> VBoxContainer:
	var block: VBoxContainer = VBoxContainer.new()
	var hints: PackedStringArray = str(property.get("hint_string", "")).split(";")
	var value_info: Dictionary = _element_info({"name": property["name"], "hint_string": hints[1]}) if hints.size() == 2 else {"name": property["name"], "type": TYPE_NIL}
	for key: Variant in value:
		var title: Label = BFEditorUI.label(str(key))
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var field: Control = make_field(value_info, value[key], func(new_value: Variant) -> void:
			var copy: Dictionary = value.duplicate(false)
			copy[key] = new_value
			report.call(copy))
		field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		block.add_child(BFEditorUI.row([title, field, BFEditorUI.button("×", func() -> void:
			var copy: Dictionary = value.duplicate(false)
			copy.erase(key)
			report.call(copy), "Remove")]))
	var add_key: Callable = func(text: String) -> void:
		var copy: Dictionary = value.duplicate(false)
		copy[StringName(text) if value.get_typed_key_builtin() != TYPE_STRING else text] = _empty_value(int(value_info["type"]))
		report.call(copy)
	var tools: HBoxContainer = BFEditorUI.row([BFEditorUI.button("Add", func() -> void: BFEditorUI.ask_text(self, "Name", "", add_key))])
	var options: PackedStringArray = suggest.call(StringName(str(property["name"]))) if suggest.is_valid() else PackedStringArray()
	if not options.is_empty():
		tools.add_child(_suggestion_menu(options, add_key))
	block.add_child(tools)
	return block


## Lists of numbers, points and texts, one entry per line.
func _packed_field(property: Dictionary, value: Variant, report: Callable) -> VBoxContainer:
	var type: int = property["type"]
	if value == null:
		value = type_convert([], type)
	if type == TYPE_PACKED_VECTOR3_ARRAY or type == TYPE_PACKED_STRING_ARRAY:
		var info: Dictionary = {"name": property["name"], "hint_string": "%d:" % (TYPE_VECTOR3 if type == TYPE_PACKED_VECTOR3_ARRAY else TYPE_STRING)}
		return _array_field(info, Array(value), func(list: Array) -> void: report.call(type_convert(list, type)))
	var block: VBoxContainer = VBoxContainer.new()
	var input: LineEdit = LineEdit.new()
	var words: PackedStringArray = PackedStringArray()
	for item: Variant in Array(value):
		words.append(str(item))
	input.text = ", ".join(words)
	var before: String = input.text
	var send: Callable = func(text: String) -> void:
		if text == before:
			return
		var list: Array = []
		for word: String in text.split(",", false):
			list.append(word.strip_edges().to_int() if type == TYPE_PACKED_INT32_ARRAY else word.strip_edges().to_float())
		report.call(type_convert(list, type))
	input.text_submitted.connect(send)
	input.focus_exited.connect(func() -> void: send.call(input.text))
	block.add_child(input)
	return block
