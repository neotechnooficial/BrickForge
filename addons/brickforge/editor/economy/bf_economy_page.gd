@tool
class_name BFEconomyPage
extends TabContainer
## Collectibles, rewards, prices, extras, codes and an overview of the whole project.

const SETTINGS_ID: StringName = &"core.collectibles"
const SELLABLE: Array[StringName] = [&"characters", &"vehicles", &"extras"]

var undo_redo: EditorUndoRedoManager
var types: BFSimpleContentPage = BFSimpleContentPage.new()
var extras: BFSimpleContentPage = BFSimpleContentPage.new()
var history: BFEditHistory
var settings: BFEconomySettings
## Things whose price or unlock rule was changed here.
var changed_items: Array[Resource] = []

var _overview: VBoxContainer = VBoxContainer.new()
var _catalog: VBoxContainer = VBoxContainer.new()
var _rules: VBoxContainer = VBoxContainer.new()
var _codes: VBoxContainer = VBoxContainer.new()
var _suggest: BFSuggest = BFSuggest.new()
var _is_refreshing: bool = false


func _ready() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	history = BFEditHistory.new(undo_redo)
	settings = BF.api.config.module_settings.get(SETTINGS_ID) as BFEconomySettings
	if settings == null:
		settings = BFEconomySettings.make_default()
	history.context = BF.api.config
	_add_tab("Overview", _overview, false)
	types.undo_redo = undo_redo
	types.name = "Collectibles"
	types.note = "Rename the built-in kinds or add your own. The HUD, menus and Level Editor follow."
	types.ready.connect(types.setup_simple.bind(&"collectible_types", "collectible", true))
	types._make_new_item = func() -> Resource: return BFCollectibleType.new()
	add_child(types)
	_add_tab("Shop catalog", _catalog, true)
	extras.undo_redo = undo_redo
	extras.name = "Extras"
	extras.note = "A red brick with the id of the extra as its reward puts it into the shop."
	extras._suggest.extra[&"effect"] = func() -> PackedStringArray: return PackedStringArray(BF.api.registry.get_ids(&"extra_effects"))
	extras.ready.connect(extras.setup_simple.bind(&"extras", "extra", false))
	extras._make_new_item = func() -> Resource: return BFExtra.make(&"", "New Extra", "", &"core.studs", 2.0, 10000)
	add_child(extras)
	_add_tab("Studs and rules", _rules, true)
	_add_tab("Codes and hints", _codes, true)
	_suggest.extra[&"id"] = func() -> PackedStringArray:
		var ids: PackedStringArray = PackedStringArray()
		for category: StringName in SELLABLE:
			ids.append_array(PackedStringArray(BF.api.content.get_ids(category)))
		return ids
	visibility_changed.connect(func() -> void:
		if is_visible_in_tree():
			refresh())
	refresh()


func _add_tab(title: String, content: VBoxContainer, can_save: bool) -> void:
	var box: VBoxContainer = VBoxContainer.new()
	box.name = title
	if can_save:
		box.add_child(BFEditorUI.row([BFEditorUI.button("Save", save), BFEditorUI.label("Ctrl+Z undoes a change.", true)]))
	box.add_child(BFEditorUI.scroll(content))
	add_child(box)


func queue_refresh() -> void:
	if not _is_refreshing:
		_is_refreshing = true
		_do_refresh.call_deferred()


func _do_refresh() -> void:
	_is_refreshing = false
	refresh()


func refresh() -> void:
	for box: VBoxContainer in [_overview, _catalog, _rules, _codes] as Array[VBoxContainer]:
		BFEditorUI.clear(box)
	_fill_overview()
	_fill_catalog()
	_make_panel(_rules, [&"hints", &"codes"])
	var hidden: Array[StringName] = []
	for property: Dictionary in BFPropertyPanel.list_properties(settings):
		if property["name"] not in ["hints", "codes"]:
			hidden.append(property["name"])
	_make_panel(_codes, hidden, false)


func _make_panel(parent: Node, hidden: Array[StringName], with_headings: bool = true) -> void:
	var panel: BFPropertyPanel = BFPropertyPanel.new()
	panel.suggest = _suggest.get_options
	parent.add_child(panel)
	panel.show_object(settings, hidden, with_headings)
	panel.value_changed.connect(change_setting)


func change_setting(property: StringName, value: Variant) -> void:
	history.set_value("Change %s" % String(property).capitalize(), settings, property, value, queue_refresh)


func _fill_overview() -> void:
	var report: BFEconomyReport = BFEconomyReport.make()
	var grid: GridContainer = GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override(&"h_separation", 28)
	grid.add_theme_constant_override(&"v_separation", 8)
	for title: String in ["Level", "Studs placed / target", "Collectibles", "Gold bricks", ""]:
		grid.add_child(BFEditorUI.heading(title))
	for row: BFEconomyReport.Row in report.rows:
		grid.add_child(BFEditorUI.label(row.level.display_name))
		var bar: ProgressBar = ProgressBar.new()
		bar.custom_minimum_size.x = 220.0 * BFEditorUI.scale()
		bar.max_value = maxi(row.level.stud_target, 1)
		bar.value = row.studs
		bar.show_percentage = false
		bar.modulate = Color("ff9a7a") if row.studs < row.level.stud_target else Color.WHITE
		var numbers: VBoxContainer = VBoxContainer.new()
		numbers.add_child(BFEditorUI.label("%s / %s" % [BFBinding.group_digits(row.studs), BFBinding.group_digits(row.level.stud_target)]))
		numbers.add_child(bar)
		grid.add_child(numbers)
		var names: PackedStringArray = PackedStringArray()
		for id: StringName in row.found:
			var type: BFCollectibleType = BFCollectibleType.find(id)
			names.append("%d %s" % [row.found[id], type.plural_name if type != null else String(id)])
		grid.add_child(BFEditorUI.label("\n".join(names)))
		var total: int = 0
		var sources: PackedStringArray = PackedStringArray()
		for source: String in row.gold_bricks:
			total += row.gold_bricks[source]
			if row.gold_bricks[source] > 0:
				sources.append("%s %d" % [source, row.gold_bricks[source]])
		grid.add_child(BFEditorUI.label(str(total)))
		grid.add_child(BFEditorUI.label(", ".join(sources), true))
	_overview.add_child(grid)
	_overview.add_child(BFEditorUI.label("Gold bricks in all levels: %d" % report.get_gold_total()))
	_overview.add_child(BFEditorUI.heading("Check"))
	if report.problems.is_empty():
		_overview.add_child(BFEditorUI.label("✔ No problems"))
	for problem: String in report.problems:
		_overview.add_child(BFEditorUI.label("✘ " + problem))


func _fill_catalog() -> void:
	const PLACES: Array[String] = ["shop", "character_screen", "both", "nowhere"]
	_catalog.add_child(BFEditorUI.row([
		BFEditorUI.label("Players buy characters"),
		BFEditorUI.option(["in the shop", "on the character screen", "in both places", "nowhere"], PLACES.find(settings.buy_characters), func(index: int) -> void: change_setting(&"buy_characters", PLACES[index])),
	]))
	_catalog.add_child(BFEditorUI.label("Token: must be found in a level and then paid. Buy: on sale from the beginning.", true))
	for category: StringName in SELLABLE:
		_catalog.add_child(BFEditorUI.heading(String(category).capitalize()))
		var grid: GridContainer = GridContainer.new()
		grid.columns = 4
		grid.add_theme_constant_override(&"h_separation", 18)
		_catalog.add_child(grid)
		for id: StringName in BFProgress.list_ids(category):
			var item: Resource = BF.api.content.get_item(category, id)
			var rule: BFUnlockRule = item.get(&"unlock")
			if rule == null or String(id).begins_with("custom_"):
				continue
			grid.add_child(BFEditorUI.label(str(item.get(&"display_name"))))
			grid.add_child(BFEditorUI.option(PackedStringArray(BFUnlockRule.Kind.keys().map(func(key: String) -> String: return key.capitalize())), rule.kind,
				func(index: int) -> void: change_rule(category, id, &"kind", index)))
			grid.add_child(_make_rule_field(category, id, rule))
			grid.add_child(BFEditorUI.label("" if not item.resource_path.is_empty() else "built in", true))


func _make_rule_field(category: StringName, id: StringName, rule: BFUnlockRule) -> Control:
	match rule.kind:
		BFUnlockRule.Kind.TOKEN, BFUnlockRule.Kind.BUY, BFUnlockRule.Kind.GOLD_BRICKS:
			var property: StringName = &"amount" if rule.kind == BFUnlockRule.Kind.GOLD_BRICKS else &"price"
			var box: SpinBox = SpinBox.new()
			box.max_value = 100000000.0
			box.step = 1.0
			box.set_value_no_signal(float(str(rule.get(property))))
			box.suffix = "gold bricks" if property == &"amount" else "studs"
			box.custom_minimum_size.x = 170.0 * BFEditorUI.scale()
			box.value_changed.connect(func(value: float) -> void: change_rule(category, id, property, roundi(value)))
			return box
		BFUnlockRule.Kind.STORY, BFUnlockRule.Kind.MINIKIT:
			var ids: Array[StringName] = BF.api.content.get_ids(&"levels")
			if rule.level not in ids:
				# Shows a missing level instead of a wrong one.
				ids.append(rule.level)
			return BFEditorUI.option(PackedStringArray(ids), ids.find(rule.level), func(index: int) -> void: change_rule(category, id, &"level", ids[index]))
	return BFEditorUI.label("")


func change_rule(category: StringName, id: StringName, property: StringName, value: Variant) -> void:
	var item: Resource = BF.api.content.get_item(category, id)
	var rule: BFUnlockRule = (item.get(&"unlock") as BFUnlockRule).duplicate() as BFUnlockRule
	rule.set(property, value)
	if item not in changed_items:
		changed_items.append(item)
	history.set_value("Change price of %s" % item.get(&"display_name"), item, &"unlock", rule, queue_refresh)


func save() -> void:
	var config: BFGameConfig = BF.api.config
	config.module_settings[SETTINGS_ID] = settings
	var result: Error = BFEditorUI.save_resource(config, BFGameConfig.DEFAULT_PATH)
	for item: Resource in changed_items:
		var category: String = "characters" if item is BFCharacterDef else ("extras" if item is BFExtra else "vehicles")
		var path: String = item.resource_path if not item.resource_path.is_empty() else "%s/%s/%s.tres" % [config.content_root, category, item.get(&"id")]
		if BFEditorUI.save_resource(item, path) != OK:
			result = ERR_CANT_CREATE
	if result == OK:
		changed_items.clear()
	else:
		BFEditorUI.message(self, "Save", "Not everything could be saved.")
	(BF.service(&"economy") as BFEconomy).apply_settings(settings)
