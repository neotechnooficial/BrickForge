@tool
class_name BFFigurePanel
extends VBoxContainer
## Colors and parts of a figure. Used by the pages for characters, enemies and bosses.

const COLORS: Array[Array] = [
	["Skin", &"skin"], ["Hair", &"hair"], ["Hat", &"headgear_color"], ["Torso", &"torso"], ["Arms", &"arms"], ["Hands", &"hands"],
	["Hips", &"hips"], ["Legs", &"legs"], ["Details", &"accent"], ["Items", &"item_color"], ["Wings, tail", &"extra_color"],
]

var _page: BFContentPage


## [param page] stores the changes. [param with_body] also shows the name, the group and the body type.
func edit(page: BFContentPage, def: BFCharacterDef, look: BFFigureAppearance, with_body: bool = true) -> void:
	_page = page
	BFEditorUI.clear(self)
	if with_body:
		var fields: Array[StringName] = [&"body_type"]
		if page.item == def:
			page._suggest.extra[&"group"] = _get_groups
			fields = [&"display_name", &"group", &"body_type", &"icon", &"icon_border"]
			if def.icon_border == "color":
				fields.append(&"icon_border_color")
			add_child(_make_icon_preview(def, look))
		page.make_panel(self, def, [], fields)
		if def.body_type == &"core.custom":
			page.make_panel(self, def, [], [&"custom_scene"] as Array[StringName])
	add_child(BFEditorUI.heading("Colors"))
	var grid: GridContainer = GridContainer.new()
	grid.columns = 4
	for entry: Array in COLORS:
		var property: StringName = entry[1]
		var picker: ColorPickerButton = ColorPickerButton.new()
		picker.color = look.get(property) if property != &"headgear_color" else look.get_headgear_color()
		picker.edit_alpha = false
		picker.custom_minimum_size = Vector2(64.0, 26.0) * BFEditorUI.scale()
		picker.popup_closed.connect(func() -> void:
			if picker.color != look.get(property):
				page.change(look, property, picker.color))
		grid.add_child(BFEditorUI.label(str(entry[0])))
		grid.add_child(picker)
	add_child(grid)
	if def.body_type in [&"core.minifig", &"core.big_fig"]:
		add_child(BFEditorUI.heading("Parts"))
		_add_part("Hair or hat", look, &"headgear", ["Hair", "Hats"])
		if def.body_type == &"core.minifig":
			_add_part("Right hand", look, &"right_hand", ["Tools", "Bars", "Shields"])
			_add_part("Left hand", look, &"left_hand", ["Shields", "Tools", "Bars"])
			_add_part("Around the neck", look, &"neck", ["Neck"])
			_add_part("On the back", look, &"back", ["Neck", "Hats"])
			page.make_panel(self, look, [], [&"cape", &"short_legs", &"wings", &"tail"] as Array[StringName])
	page.make_panel(self, look, [], [&"scale"] as Array[StringName])


## The icon as players see it.
static func _make_icon_preview(def: BFCharacterDef, look: BFFigureAppearance) -> Control:
	var result: Control = Control.new()
	result.custom_minimum_size = Vector2.ONE * 96.0 * BFEditorUI.scale()
	var picture: Texture2D = BFPortraits.get_character(def, look)
	var border: Color = BFPortraits.get_border(def, BFHud.find_theme())
	result.draw.connect(func() -> void: BFPortraits.draw_badge(result, picture, result.size * 0.5, result.size.y * 0.48, Color("101216"), border))
	return result


static func _get_groups() -> PackedStringArray:
	var result: PackedStringArray = PackedStringArray(["Heroes", "Villains", "Magic", "Robots", "Creatures"])
	for id: StringName in BF.api.content.get_ids(&"characters"):
		var group: String = (BF.api.content.get_item(&"characters", id) as BFCharacterDef).group
		if group not in result:
			result.append(group)
	return result


func _add_part(title: String, look: BFFigureAppearance, property: StringName, categories: PackedStringArray) -> void:
	var button: BFPartButton = BFPartButton.new(str(look.get(property)), categories)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.part_chosen.connect(func(id: String) -> void: _page.change(look, property, id))
	var label: Label = BFEditorUI.label(title)
	label.custom_minimum_size.x = 120.0 * BFEditorUI.scale()
	add_child(BFEditorUI.row([label, button]))


static func make_random(source: BFFigureAppearance) -> BFFigureAppearance:
	var look: BFFigureAppearance = source.duplicate() as BFFigureAppearance
	var pick: Callable = func(category: String) -> String:
		var ids: Array = (BFParts.get_catalog().get(category, {}) as Dictionary).keys()
		return str(ids.pick_random()) if not ids.is_empty() else ""
	look.torso = Color.from_hsv(randf(), randf_range(0.3, 0.9), randf_range(0.3, 0.9))
	look.arms = look.torso if randf() < 0.7 else look.torso.darkened(0.3)
	look.legs = Color.from_hsv(randf(), randf_range(0.2, 0.8), randf_range(0.2, 0.8))
	look.hips = look.legs
	look.accent = Color.from_hsv(randf(), randf_range(0.2, 0.9), randf_range(0.6, 1.0))
	look.hair = [Color("582a12"), Color("1b1b1b"), Color("d8b060"), Color("a04a20"), Color("c0c0c0")].pick_random()
	look.headgear = pick.call("Hair" if randf() < 0.6 else "Hats")
	look.face = BFFigurePrints.FACES.keys().filter(func(id: String) -> bool: return id != "none").pick_random()
	look.torso_pattern = BFFigurePrints.TORSOS.keys().pick_random()
	look.right_hand = pick.call("Tools") if randf() < 0.6 else ""
	return look
