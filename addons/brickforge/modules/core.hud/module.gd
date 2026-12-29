@tool
extends BFModule

var _widgets: Dictionary[StringName, GDScript] = {
	&"core.label": BFLabelWidget, &"core.hearts": BFHeartsWidget, &"core.stud_counter": BFStudCounterWidget,
	&"core.bar": BFBarWidget, &"core.collectible_counter": BFCollectibleCounterWidget,
	&"core.button": BFButtonWidget, &"core.panel": BFPanelWidget, &"core.list": BFListWidget, &"core.image": BFImageWidget,
	&"core.portrait": BFPortraitWidget, &"core.message": BFMessageWidget, &"core.keypad": BFKeypadWidget,
	&"core.slider": BFSliderWidget, &"core.toggle": BFToggleWidget, &"core.choice": BFChoiceWidget, &"core.controls": BFControlsWidget,
	&"core.prompt": BFPromptWidget, &"core.minimap": BFMinimapWidget, &"core.compass": BFCompassWidget, &"core.ability_icons": BFAbilityIconsWidget,
	&"core.party": BFPartyWidget, &"core.reticle": BFReticleWidget, &"core.subtitle": BFSubtitleWidget, &"core.scroll_text": BFScrollTextWidget,
}


func _register(api: BFApi) -> void:
	for id: StringName in _widgets:
		api.hud.register_widget_script(id, _widgets[id])
	BFHudSources.register(api)
	api.events.declare(&"screen_opened", {&"id": TYPE_STRING_NAME})
	api.events.declare(&"home_requested", {&"aborted": TYPE_BOOL}, true)
	var menus: BFMenus = BFMenus.new()
	menus.name = "Menus"
	api.host.add_child(menus)
	api.services.provide(&"menus", menus, BFMenus)
	for screen: BFScreenData in BFDefaultScreens.make_all():
		api.hud.register_screen(screen.id, screen)
		# Editors list built-in screens and layouts next to those of the project.
		api.content.add(&"screens", screen)
	for context: StringName in BFDefaultLayouts.CONTEXTS:
		api.content.add(&"hud_layouts", BFDefaultLayouts.make_hud(context))
	for theme: BFHudTheme in BFDefaultLayouts.make_themes():
		api.content.add(&"hud_themes", theme)
	var options: BFOptions = BFOptions.new()
	api.services.provide(&"options", options, BFOptions)
	if not Engine.is_editor_hint():
		options.load_file()
	api.flow.make_loading_screen = menus.make_loading_screen
	BFMenuActions.register(menus, api)
	var wheels: BFWheels = BFWheels.new()
	wheels.name = "Wheels"
	api.host.add_child(wheels)
	api.events.subscribe(&"level_completed", _show_results)
	api.events.subscribe(&"level_started", func(event: BFEvent) -> void: (event.data[&"level"] as Node).add_child(BFHud.new()))
	api.events.subscribe(&"interactable_refused", _explain)


func _explain(event: BFEvent) -> void:
	var item: BFInteractable = event.data[&"interactable"]
	var names: PackedStringArray = PackedStringArray()
	for id: StringName in item.required.get_hint_tags():
		var tag: BFAbilityTag = BF.api.registry.get_entry(&"ability_tags", id)
		names.append(tag.display_name if tag != null else String(id))
	if not names.is_empty():
		BFHud.show_message("You need: %s" % " or ".join(names))


func _show_results(event: BFEvent) -> void:
	var level: BFLevel = BFLevel.current
	var result: Dictionary = event.data[&"result"]
	var names: PackedStringArray = PackedStringArray(result[&"unlocked_names"] as Array)
	result[&"unlocked_text"] = "Unlocked: %s" % ", ".join(names) if not names.is_empty() else ""
	result[&"challenge_text"] = "Challenges done: %d" % result[&"challenges"] if int(result[&"challenges"]) > 0 else ""
	BFMenus.get_default().values["result"] = result
	# Let the party celebrate first.
	await level.get_tree().create_timer(1.6).timeout
	if is_instance_valid(level) and level.is_inside_tree():
		BFMenus.get_default().open(&"results")


func _start(_api: BFApi) -> void:
	# Now the sound buses exist.
	BFOptions.get_default().apply_all()
