@tool
class_name BFFighterPage
extends BFContentPage
## Base of the pages for enemies and bosses: library, stage and a tab for the figure.

var stage: BFCharacterStage = BFCharacterStage.new()

var _figure_menu: MenuButton = MenuButton.new()
var _figure_panel: BFFigurePanel = BFFigurePanel.new()
var _figure_rules: VBoxContainer = VBoxContainer.new()
var _tabs: TabContainer = TabContainer.new()


func setup_fighter(content_category: StringName, noun: String, tabs: Array[Array]) -> void:
	BFAbilityPresets.install()
	BFPropertyPanel.resource_choices[&"BFEnemyAttack"] = get_attack_choices
	setup_page(content_category, noun, func(thing: Resource) -> Texture2D: return BFPortraits.get_character(thing.get(&"figure") as BFCharacterDef))
	var bar: HFlowContainer = HFlowContainer.new()
	add_child(bar)
	bar.add_child(_title)
	bar.add_child(BFEditorUI.button("Save", save))
	_figure_menu.text = "Look of a character…"
	_figure_menu.flat = false
	_figure_menu.about_to_popup.connect(_fill_figure_menu)
	_figure_menu.get_popup().index_pressed.connect(func(index: int) -> void: use_figure(StringName(str(_figure_menu.get_popup().get_item_metadata(index)))))
	bar.add_child(_figure_menu)
	bar.add_child(BFEditorUI.button("Surprise me", func() -> void: change(get_figure(), &"appearance", BFFigurePanel.make_random(get_figure().appearance)), "A random look. Undo with Ctrl+Z"))
	bar.add_child(BFEditorUI.button("▶ Try", func() -> void:
		if save():
			try_out({"kind": noun}), "Fight on the test course"))
	var split: HSplitContainer = HSplitContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(split)
	split.add_child(library)
	var right: HSplitContainer = HSplitContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.add_child(right)
	stage.size_flags_stretch_ratio = 1.2
	right.add_child(stage)
	_tabs.custom_minimum_size.x = 480.0 * BFEditorUI.scale()
	right.add_child(_tabs)
	for entry: Array in tabs + [["Figure", _figure_panel], ["Body and abilities", _figure_rules]]:
		var scroll: ScrollContainer = BFEditorUI.scroll(entry[1] as Control)
		scroll.name = str(entry[0])
		_tabs.add_child(scroll)
	add_child(_status)
	open_first()


func get_figure() -> BFCharacterDef:
	return item.get(&"figure") as BFCharacterDef


func get_problems() -> PackedStringArray:
	return item.call(&"get_problems")


## Attacks for the "Add" menus.
static func get_attack_choices() -> Array:
	var result: Array = []
	for id: StringName in BF.api.registry.get_ids(&"enemy_attacks"):
		var script: GDScript = BF.api.registry.get_entry(&"enemy_attacks", id)
		var sample: BFEnemyAttack = script.new()
		result.append([sample.get_title(), func() -> Resource: return script.new()])
	return result


func _fill_figure_menu() -> void:
	var popup: PopupMenu = _figure_menu.get_popup()
	popup.clear()
	for id: StringName in BF.api.content.get_ids(&"characters"):
		var def: BFCharacterDef = BF.api.content.get_item(&"characters", id) as BFCharacterDef
		popup.add_icon_item(BFPortraits.get_character(def), def.display_name)
		popup.set_item_metadata(-1, id)
	popup.max_size.y = 600


## Copies look, body and abilities of a playable character.
func use_figure(id: StringName) -> void:
	var source: BFCharacterDef = BF.api.content.get_item(&"characters", id) as BFCharacterDef
	var copy: BFCharacterDef = source.duplicate(true) as BFCharacterDef
	copy.variants = []
	copy.wheel = []
	copy.unlock = BFUnlockRule.new()
	change(item, &"figure", copy)


func _show_item() -> void:
	if get_figure() == null:
		item.set(&"figure", BFCharacterDef.new())
	if get_figure().appearance == null:
		get_figure().appearance = BFFigureAppearance.new()


func _refresh() -> void:
	stage.show_character(get_figure())
	_figure_panel.edit(self, get_figure(), get_figure().appearance)
	BFEditorUI.clear(_figure_rules)
	make_panel(_figure_rules, get_figure(), [
		&"id", &"display_name", &"group", &"body_type", &"appearance", &"custom_scene", &"variants", &"wheel", &"wheel_name", &"unlock", &"fears", &"fidgets", &"victory"] as Array[StringName])
	_refresh_tabs()
	var problems: PackedStringArray = get_problems()
	_status.text = "✔ No problems" if problems.is_empty() else "✘ " + "   ✘ ".join(problems)


## Override to fill your own tabs.
func _refresh_tabs() -> void:
	pass


func save() -> bool:
	if get_figure().id != StringName(str(item.get(&"id"))):
		get_figure().id = StringName(str(item.get(&"id")))
	get_figure().display_name = str(item.get(&"display_name"))
	if not super():
		return false
	BFPortraits.forget("c:%s:" % item.get(&"id"))
	library.refresh()
	return true
