@tool
class_name BFCharacterPage
extends BFContentPage
## The Character Editor: look, prints, abilities, combat, outfits and unlocking.

const PART_NAMES: Dictionary[StringName, String] = {
	&"head": "Head", &"hair": "Hair or hat", &"torso": "Body", &"hips": "Hips", &"right_leg": "Right leg", &"left_leg": "Left leg", &"short_legs": "Legs",
	&"right_arm": "Right arm", &"left_arm": "Left arm", &"right_hand": "Right hand", &"left_hand": "Left hand",
}

var stage: BFCharacterStage = BFCharacterStage.new()
var prints: BFPrintEditor = BFPrintEditor.new()
## Index of the edited outfit, -1 is the normal look.
var outfit: int = -1

var _look_menu: OptionButton
var _figure_panel: BFFigurePanel = BFFigurePanel.new()
var _print_panel: VBoxContainer = VBoxContainer.new()
var _print_top: VBoxContainer = VBoxContainer.new()
var _ability_panel: VBoxContainer = VBoxContainer.new()
var _rules_panel: VBoxContainer = VBoxContainer.new()
var _outfit_panel: VBoxContainer = VBoxContainer.new()
var _unlock_panel: VBoxContainer = VBoxContainer.new()
var _part: StringName = &"torso"
var _side: StringName = &"front"
var _tabs: TabContainer = TabContainer.new()


func _ready() -> void:
	BFAbilityPresets.install()
	setup_page(&"characters", "character", func(def: Resource) -> Texture2D: return BFPortraits.get_character(def as BFCharacterDef))
	var bar: HFlowContainer = HFlowContainer.new()
	add_child(bar)
	bar.add_child(_title)
	bar.add_child(BFEditorUI.button("Save", save))
	_look_menu = BFEditorUI.option([], -1, func(index: int) -> void: edit_outfit(index - 1))
	_look_menu.tooltip_text = "Which look you are changing"
	bar.add_child(_look_menu)
	bar.add_child(BFEditorUI.button("Surprise me", randomize_look, "A random look. Undo with Ctrl+Z"))
	bar.add_child(BFEditorUI.button("▶ Try", func() -> void:
		if save():
			try_out({"kind": "character"}), "Play this character on the test course"))
	var split: HSplitContainer = HSplitContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(split)
	split.add_child(library)
	var right: HSplitContainer = HSplitContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.add_child(right)
	stage.size_flags_stretch_ratio = 1.6
	right.add_child(stage)
	_tabs.custom_minimum_size.x = 440.0 * BFEditorUI.scale()
	right.add_child(_tabs)
	_print_panel.add_child(_print_top)
	_print_panel.add_child(prints)
	prints.art_changed.connect(_on_art_changed)
	prints.brush.painted.connect(_on_painted)
	stage.part_clicked.connect(choose_surface)
	# Clicks on the figure only paint while the painter is open.
	_tabs.tab_changed.connect(func(tab: int) -> void: stage.brush = prints.brush if tab == 1 else null)
	for entry: Array in [["Figure", _figure_panel], ["Prints", _print_panel], ["Abilities", _ability_panel], ["Rules", _rules_panel], ["Outfits", _outfit_panel], ["Unlock", _unlock_panel]]:
		var scroll: ScrollContainer = BFEditorUI.scroll(entry[1] as Control)
		scroll.name = str(entry[0])
		_tabs.add_child(scroll)
	add_child(_status)
	open_first()


func _make_new() -> Resource:
	var def: BFCharacterDef = BFCharacterDef.new()
	def.unlock.kind = BFUnlockRule.Kind.START
	return def


func get_def() -> BFCharacterDef:
	return item as BFCharacterDef


func get_variant() -> BFCharacterVariant:
	return get_def().variants[outfit] if outfit >= 0 and outfit < get_def().variants.size() else null


## The appearance that is being changed.
func get_look() -> BFFigureAppearance:
	var variant: BFCharacterVariant = get_variant()
	return variant.appearance if variant != null and variant.appearance != null else get_def().appearance


func _show_item() -> void:
	outfit = -1
	# Older files may share these with the default.
	if get_def().appearance == null:
		get_def().appearance = BFFigureAppearance.new()


func edit_outfit(index: int) -> void:
	outfit = index
	refresh()


func _refresh() -> void:
	outfit = mini(outfit, get_def().variants.size() - 1)
	_look_menu.clear()
	_look_menu.add_item("Normal look")
	for variant: BFCharacterVariant in get_def().variants:
		_look_menu.add_item("Outfit: %s" % variant.display_name)
	_look_menu.select(outfit + 1)
	stage.show_character(get_def(), get_variant())
	_refresh_figure()
	_refresh_prints()
	_refresh_abilities()
	_refresh_rules()
	_refresh_outfits()
	_refresh_unlock()
	var problems: PackedStringArray = get_problems()
	_status.text = "✔ No problems" if problems.is_empty() else "✘ " + "   ✘ ".join(problems)


func get_problems() -> PackedStringArray:
	var result: PackedStringArray = PackedStringArray()
	var def: BFCharacterDef = get_def()
	if not BF.api.registry.has_entry(&"body_types", def.body_type):
		result.append("Unknown body type '%s'." % def.body_type)
	if def.body_type == &"core.custom" and def.custom_scene == null:
		result.append("Choose a scene for the custom body.")
	for tag: StringName in def.get_all_tags():
		if not BF.api.content.has_item(&"ability_tags", tag):
			result.append("Unknown ability tag '%s'." % tag)
	var ids: Array[StringName] = []
	for variant: BFCharacterVariant in def.variants:
		if variant.id.is_empty() or variant.id in ids:
			result.append("Every outfit needs its own id.")
		ids.append(variant.id)
	if def.unlock == null:
		result.append("There is no unlock rule.")
	elif def.unlock.kind in [BFUnlockRule.Kind.STORY, BFUnlockRule.Kind.MINIKIT] and not BF.api.content.has_item(&"levels", def.unlock.level):
		result.append("Choose the level that unlocks this character.")
	return result


# --- Figure ------------------------------------------------------------------------------------

func _refresh_figure() -> void:
	_figure_panel.edit(self, get_def(), get_look(), outfit < 0)


func randomize_look() -> void:
	_set_look(BFFigurePanel.make_random(get_look()))


func _set_look(look: BFFigureAppearance) -> void:
	if get_variant() != null:
		change(get_variant(), &"appearance", look)
	else:
		change(get_def(), &"appearance", look)


# --- Prints ------------------------------------------------------------------------------------

func _refresh_prints() -> void:
	BFEditorUI.clear(_print_top)
	var look: BFFigureAppearance = get_look()
	make_panel(_print_top, look, [], [&"face", &"torso_pattern", &"angry_face", &"scared_face", &"happy_face"] as Array[StringName])
	_print_top.add_child(BFEditorUI.heading("Painter"))
	var parts: Dictionary[StringName, BFPaintPart] = stage.get_paint_parts()
	prints.visible = not parts.is_empty()
	if parts.is_empty():
		_print_top.add_child(BFEditorUI.label("This body cannot be painted.", true))
		return
	_print_top.add_child(BFEditorUI.label("Paint on the figure or in the picture below.", true))
	if not parts.has(_part):
		_part = parts.keys()[0]
	var part: BFPaintPart = parts[_part]
	var sides: Dictionary[StringName, BFPaintSurface.PaintSide] = part.get_surface().sides
	if not sides.has(_side):
		_side = &"around" if sides.has(&"around") else &"front"
	var names: PackedStringArray = PackedStringArray()
	for id: StringName in parts:
		names.append(PART_NAMES.get(id, String(id).capitalize()))
	_print_top.add_child(BFEditorUI.row([BFEditorUI.label("Part"), BFEditorUI.option(names, parts.keys().find(_part), func(index: int) -> void: choose_surface(parts.keys()[index] as StringName, _side))]))
	var bar: HFlowContainer = HFlowContainer.new()
	for id: StringName in BFPaintSurface.SIDES:
		if sides.has(id):
			var button: Button = BFEditorUI.button("Face and around" if id == &"around" else String(id).capitalize(), choose_surface.bind(_part, id))
			button.toggle_mode = true
			button.button_pressed = id == _side
			bar.add_child(button)
	bar.add_child(BFEditorUI.button("Remove all paint", clear_paint, "From the whole figure"))
	_print_top.add_child(bar)
	prints.edit(look.get_art(part.get_key(_side)), part.color, part.prints.get(_side, []) as Array, sides[_side], part.get_surface().get_flat_mesh(_side))


## Chooses what the picture of the painter shows.
func choose_surface(part: StringName, side: StringName) -> void:
	if part == _part and side == _side:
		return
	_part = part
	_side = side
	prints.selected = -1
	_refresh_prints()


func _on_art_changed(art: BFPrintArt) -> void:
	_store_paint({stage.get_paint_parts()[_part].get_key(_side): art} as Dictionary[String, BFPrintArt])


## Something was painted on the figure.
func _on_painted(changes: Dictionary[String, Array]) -> void:
	var pictures: Dictionary[String, BFPrintArt] = {}
	for key: String in changes:
		pictures[key] = changes[key][2]
	var first: Array = changes.values()[0]
	_part = (first[0] as BFPaintPart).id
	_side = first[1]
	prints.selected = -1
	_store_paint(pictures)


func clear_paint() -> void:
	var pictures: Dictionary[String, BFPrintArt] = {}
	for key: String in get_look().paint.keys() + BFFigureAppearance.NAMED_ART.keys():
		pictures[key] = null
	prints.selected = -1
	_store_paint(pictures)


func _store_paint(pictures: Dictionary[String, BFPrintArt]) -> void:
	_set_look(get_look().with_art(pictures))


# --- Abilities ---------------------------------------------------------------------------------

func _refresh_abilities() -> void:
	BFEditorUI.clear(_ability_panel)
	var owner_item: Resource = get_variant() if get_variant() != null else get_def()
	if get_variant() != null:
		_ability_panel.add_child(BFEditorUI.label("Abilities of this outfit. An empty list keeps the normal ones.", true))
	_ability_panel.add_child(BFEditorUI.heading("Can do"))
	var flow: HFlowContainer = HFlowContainer.new()
	var tags: Array[StringName] = owner_item.get(&"tags")
	var all: Array[StringName] = get_def().get_all_tags()
	for id: StringName in BF.api.content.get_ids(&"ability_tags"):
		var tag: BFAbilityTag = BF.api.content.get_item(&"ability_tags", id) as BFAbilityTag
		var chip: Button = BFEditorUI.button(tag.display_name, Callable(), tag.description)
		chip.toggle_mode = true
		chip.set_pressed_no_signal(id in tags)
		if id in tags:
			chip.modulate = Color.WHITE.lerp(tag.color, 0.55)
		elif id in all:
			chip.text = "✓ " + chip.text
			chip.tooltip_text += "\nComes from an ability below."
		chip.toggled.connect(func(_on: bool) -> void: toggle_tag(id))
		flow.add_child(chip)
	_ability_panel.add_child(flow)
	_ability_panel.add_child(BFEditorUI.heading("Powers and weapons"))
	_ability_panel.add_child(BFEditorUI.label("\"special\" is the second button, \"attack\" replaces the normal blow.", true))
	make_panel(_ability_panel, owner_item, [], [&"abilities"] as Array[StringName])
	if get_variant() == null:
		_ability_panel.add_child(BFEditorUI.heading("Tools or spells to choose from"))
		make_panel(_ability_panel, get_def(), [], [&"wheel_name", &"wheel"] as Array[StringName])


func toggle_tag(id: StringName) -> void:
	var owner_item: Resource = get_variant() if get_variant() != null else get_def()
	var tags: Array[StringName] = (owner_item.get(&"tags") as Array[StringName]).duplicate()
	if id in tags:
		tags.erase(id)
	else:
		tags.append(id)
	change(owner_item, &"tags", tags)


## Adds one of the ready-made abilities by name.
func add_ability(preset: String) -> void:
	for choice: Array in BFAbilityPresets.get_choices():
		if choice[0] == preset:
			var owner_item: Resource = get_variant() if get_variant() != null else get_def()
			var list: Array[BFAbility] = (owner_item.get(&"abilities") as Array[BFAbility]).duplicate()
			list.append((choice[1] as Callable).call() as BFAbility)
			change(owner_item, &"abilities", list)
			return


func _refresh_rules() -> void:
	BFEditorUI.clear(_rules_panel)
	make_panel(_rules_panel, get_def(), [
		&"id", &"display_name", &"group", &"icon", &"icon_border", &"icon_border_color", &"body_type", &"appearance", &"custom_scene", &"tags", &"abilities", &"variants", &"wheel", &"wheel_name", &"unlock"] as Array[StringName])


# --- Outfits and unlocking ---------------------------------------------------------------------

func _refresh_outfits() -> void:
	BFEditorUI.clear(_outfit_panel)
	_outfit_panel.add_child(BFEditorUI.label("Outfits are other looks of the same character. They can have\ntheir own abilities, and outfit pads in levels can put them on.", true))
	_outfit_panel.add_child(BFEditorUI.button("New outfit…", func() -> void: BFEditorUI.ask_text(self, "Name of the outfit", "", add_outfit)))
	for index: int in get_def().variants.size():
		var variant: BFCharacterVariant = get_def().variants[index]
		var title: Label = BFEditorUI.heading(variant.display_name)
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_outfit_panel.add_child(BFEditorUI.row([title, BFEditorUI.button("Edit look", edit_outfit.bind(index)), BFEditorUI.button("Delete", delete_outfit.bind(index))]))
		make_panel(_outfit_panel, variant, [], [&"id", &"display_name", &"icon", &"unlock"] as Array[StringName])


## Starts with a copy of the normal look.
func add_outfit(display_name: String) -> void:
	var variant: BFCharacterVariant = BFCharacterVariant.new()
	variant.display_name = display_name
	variant.id = StringName(BFEditorUI.to_id(display_name))
	variant.appearance = get_def().appearance.duplicate(true) as BFFigureAppearance
	var list: Array[BFCharacterVariant] = get_def().variants.duplicate()
	list.append(variant)
	outfit = list.size() - 1
	change(get_def(), &"variants", list)


func delete_outfit(index: int) -> void:
	var list: Array[BFCharacterVariant] = get_def().variants.duplicate()
	list.remove_at(index)
	outfit = -1
	change(get_def(), &"variants", list)


func _refresh_unlock() -> void:
	BFEditorUI.clear(_unlock_panel)
	_unlock_panel.add_child(BFEditorUI.label("How players get this character:\nStart, Story (finish a level), Token (find it, then buy), Buy,\nMinikit (all minikits of a level), Gold bricks, or Custom.", true))
	if get_def().unlock != null:
		make_panel(_unlock_panel, get_def().unlock)


func save() -> bool:
	if not super():
		return false
	BFPortraits.forget("c:%s:" % get_def().id)
	library.refresh()
	return true
