@tool
extends BFModule


func _register(api: BFApi) -> void:
	api.events.declare(&"quest_started", {&"id": TYPE_STRING_NAME})
	api.events.declare(&"quest_finished", {&"id": TYPE_STRING_NAME})
	api.events.declare(&"quest_failed", {&"id": TYPE_STRING_NAME})
	api.events.declare(&"race_won", {&"name": TYPE_STRING_NAME, &"seconds": TYPE_FLOAT})
	api.events.declare(&"day_phase_changed", {&"phase": TYPE_STRING})
	var quests: BFQuests = BFQuests.new()
	quests.name = "Quests"
	api.host.add_child(quests)
	api.services.provide(&"quests", quests, BFQuests)
	api.objects.register(&"core.level_door", "Level Door", "World", BFLevelDoor)
	api.objects.register(&"core.npc", "Person", "World", BFNpc)
	api.objects.register(&"core.travel_point", "Travel Point", "World", BFTravelPoint)
	api.objects.register(&"core.race", "Race Start", "World", BFRace)
	api.objects.register(&"core.race_gate", "Race Gate", "World", BFRaceGate)
	api.objects.register(&"core.quest_item", "Quest Item", "World", BFQuestItem)
	api.objects.register(&"core.photo_spot", "Photo Spot", "World", BFPhotoSpot)
	api.objects.register(&"core.random_event", "Random Event", "World", BFRandomEvent)
	api.registry.register(&"objectives", &"core.talk", BFNpcObjective)
	api.registry.register(&"objectives", &"core.escort", BFNpcObjective)
	api.registry.register(&"objectives", &"core.race", BFRaceObjective)
	api.logic.register_node(&"core.quest", "Quest", "Actions", preload("nodes/bf_logic_quest.gd"))
	api.logic.register_node(&"core.quest_event", "When a Quest …", "Events", preload("nodes/bf_logic_quest_event.gd"))
	api.hud.register_widget_script(&"core.travel_map", BFTravelMapWidget)
	api.hud.register_source(&"race", BFRace.read_source)
	api.hud.register_source(&"travel", func(_index: int) -> Variant: return {"places": BFTravel.list_places(), "worlds": BFTravel.list_worlds()})
	_add_screens(api)
	api.events.subscribe(&"home_requested", _on_home_requested)
	api.events.subscribe(&"level_started", func(event: BFEvent) -> void: BFQuests.get_default().enter_level(event.data[&"level"] as BFLevel))
	api.events.subscribe(&"collectible_found", _keep_find)


func _add_screens(api: BFApi) -> void:
	var menus: BFMenus = BFMenus.get_default()
	menus.register_action("travel", BFTravel.travel)
	menus.register_action("world", BFTravel.go_to_world)
	menus.register_action("door_play", func(_argument: String) -> void: _open_door(false))
	menus.register_action("door_free_play", func(_argument: String) -> void: _open_door(true))
	var map: BFWidgetData = BFWidgetData.make(&"core.travel_map", "Map", BFWidgetData.Anchor.TOP, Vector2(0, 110), Vector2(900, 430))
	var travel: BFScreenData = BFDefaultScreens.screen(&"travel", [BFDefaultScreens.label("Where to?", 36, 40), map, BFDefaultScreens.button("Back", "back", 562)], "Map")
	var worlds_map: BFWidgetData = map.duplicate(true) as BFWidgetData
	worlds_map.properties[&"items"] = "travel.worlds"
	var worlds: BFScreenData = BFDefaultScreens.screen(&"worlds", [BFDefaultScreens.label("Choose a world", 36, 40), worlds_map, BFDefaultScreens.button("Back", "back", 562)], "Map")
	var door: BFScreenData = BFDefaultScreens.screen(&"level_door", [
		BFDefaultScreens.label("{menu.values[door].name}", 130, 44), BFDefaultScreens.label("{menu.values[door].info}", 210, 20, "Info"),
		BFDefaultScreens.button("Free Play", "door_free_play", 300), BFDefaultScreens.button("Story", "door_play", 364), BFDefaultScreens.button("Back", "back", 428),
	], "Free Play")
	for screen: BFScreenData in [travel, worlds, door] as Array[BFScreenData]:
		screen.pauses_game = true
		api.hud.register_screen(screen.id, screen)
		api.content.add(&"screens", screen)


func _open_door(free_play: bool) -> void:
	var door: Dictionary = BFMenus.get_default().values.get("door", {})
	BFMenus.get_default().close_all()
	if door.has("id"):
		BFLevel.open(door["id"] as StringName, free_play)


## Players return to the world after a level. From the world they go to the title.
func _on_home_requested(event: BFEvent) -> void:
	if BF.api.flow.state == BFFlowService.State.HUB and event.data[&"aborted"]:
		return
	if BFTravel.go_home():
		event.cancel()


## Finds in worlds count at once.
func _keep_find(event: BFEvent) -> void:
	if not BFWorld.is_in_world() or not event.data[&"is_new"]:
		return
	var world: StringName = BFLevel.current.def.id
	var progress: BFProgress = BF.service(&"progress")
	var found: Dictionary = progress.get_level(world)["found"]
	var keys: Array = found.get_or_add(String(event.data[&"type"] as StringName), [])
	if event.data[&"key"] not in keys:
		keys.append(event.data[&"key"])
	if event.data[&"type"] == &"core.gold_brick":
		progress.add_gold_brick("world:%s:%s" % [world, event.data[&"key"]])
