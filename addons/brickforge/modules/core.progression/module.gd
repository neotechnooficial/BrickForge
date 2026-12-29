@tool
extends BFModule


func _register(api: BFApi) -> void:
	api.save.register_section(BFProgress.SECTION, BFProgress.VERSION, BFProgress.make_default_save())
	api.events.declare(&"level_started", {&"level": TYPE_OBJECT, &"id": TYPE_STRING_NAME, &"section": TYPE_INT})
	api.events.declare(&"section_completed", {&"id": TYPE_STRING_NAME, &"section": TYPE_INT})
	api.events.declare(&"level_ending", {&"level": TYPE_OBJECT}, true)
	api.events.declare(&"level_completed", {&"id": TYPE_STRING_NAME, &"result": TYPE_DICTIONARY})
	api.events.declare(&"objective_completed", {&"id": TYPE_STRING_NAME, &"data": TYPE_OBJECT})
	api.events.declare(&"checkpoint_reached", {&"checkpoint": TYPE_OBJECT})
	api.events.declare(&"character_unlocked", {&"id": TYPE_STRING_NAME})
	api.events.declare(&"item_unlocked", {&"category": TYPE_STRING_NAME, &"id": TYPE_STRING_NAME})
	api.services.provide(&"progress", BFProgress.new(), BFProgress)
	api.events.declare(&"item_bought", {&"category": TYPE_STRING_NAME, &"id": TYPE_STRING_NAME, &"price": TYPE_INT})
	api.events.declare(&"extra_toggled", {&"id": TYPE_STRING_NAME, &"active": TYPE_BOOL})
	api.services.provide(&"custom_characters", BFCustomCharacters.new(), BFCustomCharacters)
	_add_extras(api)
	var super_story: BFSuperStory = BFSuperStory.new()
	super_story.name = "SuperStory"
	api.host.add_child(super_story)
	api.services.provide(&"super_story", super_story, BFSuperStory)
	api.events.subscribe(&"collectible_found", _on_collectible_found)
	api.events.subscribe(&"enemy_defeated", _drop_loot)
	for event: StringName in [&"game_loaded", &"game_started"] as Array[StringName]:
		api.events.subscribe(event, func(_event: BFEvent) -> void: BFCustomCharacters.get_default().refresh())
	api.services.provide(&"party_rules", BFPartyRules.new(), BFPartyRules)
	api.registry.register(&"objectives", &"core.event", BFEventObjective)
	api.registry.register(&"objectives", &"core.reach", BFReachObjective)
	api.registry.register(&"objectives", &"core.collect", BFCollectObjective)
	api.registry.register(&"objectives", &"core.smash", BFSmashObjective)
	api.registry.register(&"objectives", &"core.no_defeat", BFNoDefeatObjective)
	api.registry.register(&"objectives", &"core.time", BFTimeObjective)
	api.objects.register(&"core.peril", "Character in Peril", "Collectibles", BFPeril)
	api.objects.register(&"core.gold_door", "Gold Brick Door", "Collectibles", BFGoldDoor)
	api.objects.register(&"core.showroom", "Showroom Stand", "Collectibles", BFShowroomStand)
	api.objects.register(&"core.shop", "Shop Counter", "Collectibles", BFShopCounter)
	api.objects.register(&"core.start", "Level Start", "Level", BFLevelStart)
	api.objects.register(&"core.level_end", "Level End", "Level", BFLevelEnd)
	api.objects.register(&"core.checkpoint", "Checkpoint", "Level", BFCheckpoint)
	api.events.subscribe(&"checkpoint_reached", func(_event: BFEvent) -> void:
		if api.save.current_slot >= 0:
			api.save.save_game())


## Tokens and red bricks count at once, even when the level is not finished.
func _on_collectible_found(event: BFEvent) -> void:
	var progress: BFProgress = BF.service(&"progress")
	var reward: StringName = event.data[&"reward"]
	if event.data[&"type"] == &"core.token":
		progress.add_token(reward)
	elif event.data[&"type"] == &"core.red_brick":
		progress.add_red_brick(reward)


func _drop_loot(event: BFEvent) -> void:
	var loot: Dictionary = event.data[&"loot"]
	if loot.is_empty() or not is_instance_valid(BFLevel.current):
		return
	var index: int = 0
	for id: StringName in loot:
		if BFCollectibleType.find(id) == null:
			continue
		var item: BFCollectible = BFCollectible.new()
		item.type_id = id
		item.key = "loot_%d" % item.get_instance_id()
		item.amount = maxi(int(loot[id]), 1)
		item.level = BFLevel.current
		BFLevel.current.add_effect(item)
		item.global_position = (event.data[&"position"] as Vector3) + Vector3(cos(index * 2.4), 0.3, sin(index * 2.4)) * 0.7
		index += 1


func _add_extras(api: BFApi) -> void:
	api.registry.add_category(&"extra_effects")
	for entry: Array in [
		[&"core.studs", BFSimpleEffects.Studs], [&"core.magnet", BFSimpleEffects.Magnet], [&"core.invincible", BFSimpleEffects.Invincible], [&"core.regenerate", BFSimpleEffects.Regenerate],
		[&"core.fast_build", BFSimpleEffects.FastBuild], [&"core.detector", BFSimpleEffects.Detector], [&"core.big_heads", BFSimpleEffects.BigHeads], [&"core.disguise", BFSimpleEffects.Disguise],
		[&"core.silly_sounds", BFSimpleEffects.SillySounds], [&"core.confetti", BFSimpleEffects.Confetti],
	]:
		api.registry.register(&"extra_effects", entry[0] as StringName, entry[1])
	for extra: BFExtra in [
		BFExtra.make(&"stud_x2", "Studs x2", "Every stud counts twice.", &"core.studs", 2.0, 100000),
		BFExtra.make(&"stud_x4", "Studs x4", "Every stud counts four times.", &"core.studs", 4.0, 250000),
		BFExtra.make(&"stud_x6", "Studs x6", "Every stud counts six times.", &"core.studs", 6.0, 500000),
		BFExtra.make(&"stud_x8", "Studs x8", "Every stud counts eight times.", &"core.studs", 8.0, 1000000),
		BFExtra.make(&"stud_x10", "Studs x10", "Every stud counts ten times.", &"core.studs", 10.0, 2500000),
		BFExtra.make(&"invincible", "Invincibility", "Nothing hurts the party.", &"core.invincible", 1.0, 200000),
		BFExtra.make(&"stud_magnet", "Stud Magnet", "Studs come to you.", &"core.magnet", 3.0, 50000),
		BFExtra.make(&"detector", "Collectible Detector", "Lights show what is missing.", &"core.detector", 1.0, 75000),
		BFExtra.make(&"fast_build", "Fast Build", "Build three times as fast.", &"core.fast_build", 3.0, 30000),
		BFExtra.make(&"regenerate", "Regenerate Hearts", "Hearts come back slowly.", &"core.regenerate", 4.0, 60000),
		BFExtra.make(&"big_heads", "Big Heads", "Very clever figures.", &"core.big_heads", 1.8, 10000),
		BFExtra.make(&"disguise", "Disguise", "Nobody will notice.", &"core.disguise", 1.0, 5000),
		BFExtra.make(&"silly_sounds", "Silly Sounds", "Every sound is off.", &"core.silly_sounds", 0.9, 5000),
		BFExtra.make(&"confetti", "Confetti", "Everything ends in a party.", &"core.confetti", 1.0, 8000),
	] as Array[BFExtra]:
		api.content.add(&"extras", extra)
	var extras: BFExtras = BFExtras.new()
	extras.name = "Extras"
	api.host.add_child(extras)
	api.services.provide(&"extras", extras, BFExtras)
