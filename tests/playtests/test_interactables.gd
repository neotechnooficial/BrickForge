extends GutTest
## One small check for every kind of obstacle.

const CAST: Array[StringName] = [&"t_hero", &"t_pal"]

var _bot: BFBot
var _level: BFLevel
var _data: BFLevelData


func before_each() -> void:
	BF.api = (BFKernel as BFKernelService).api
	BF.api.save.new_game(0)
	BF.api.players.join(BFPlayer.KEYBOARD)
	BFMiniGameHost.get_default().auto_solve = true
	_bot = BFBot.new(get_tree())
	_data = BFTestLevel.data()
	_data.add(&"core.block", "gate", Vector3(15, 0, 0), {&"move_offset": Vector3(0, -3, 0), &"move_seconds": 0.3})


func after_each() -> void:
	BFMiniGameHost.get_default().auto_solve = false
	if is_instance_valid(_level):
		_level.free()
	BFTestLevel.forget(CAST)
	await _bot.stop()
	BF.api.save.current_slot = -1


func _open(tags: Array[StringName] = [], abilities: Array[BFAbility] = [], pal_tags: Array[StringName] = []) -> void:
	BFTestLevel.character(&"t_hero", tags, abilities)
	BFTestLevel.character(&"t_pal", pal_tags)
	_level = BFTestLevel.open(get_tree(), _data, CAST)
	await _bot.frames(20)


func _gate() -> BFBlock:
	return _level.find_object(&"gate") as BFBlock


func _opens() -> Array[StringName]:
	return [&"gate"]


func test_every_type_can_be_placed() -> void:
	var x: float = -18.0
	var count: int = 0
	for id: StringName in BF.api.registry.get_ids(&"object_types"):
		_data.add(id, "thing", Vector3(x + (count % 12) * 3.0, 0.0, -4.0 - count / 12 * 3.0))
		count += 1
	assert_gt(count, 45)
	await _open([&"immune_fire"])
	await _bot.frames(60)
	assert_true(is_instance_valid(_level))
	for object: BFLevelObject in _level.get_objects().values():
		for action: StringName in object.get_logic_actions():
			assert_not_null(action)


func test_required_tag_blocks_and_allows() -> void:
	_data.add(&"core.repair_spot", "machine", Vector3(2, 0, 0), {&"opens": _opens(), &"seconds": 0.4})
	await _open()
	assert_false(await _bot.use(&"machine", func() -> bool: return _gate().is_open, 1.5), "needs fix")
	_bot.character().extra_tags.append(&"fix")
	assert_true(await _bot.use(&"machine", func() -> bool: return _gate().is_open, 3.0))


func test_lever_toggles() -> void:
	_data.add(&"core.lever", "lever", Vector3(2, 0, 0), {&"opens": _opens()})
	await _open()
	assert_true(await _bot.use(&"lever", func() -> bool: return _gate().is_open, 2.0))
	await _bot.frames(20)
	assert_true(await _bot.use(&"lever", func() -> bool: return not _gate().is_open, 2.0))


func test_terminal_runs_a_mini_game() -> void:
	_data.add(&"core.terminal", "terminal", Vector3(2, 0, 0), {&"opens": _opens()})
	await _open([&"hack_terminal"])
	watch_signals(BFMiniGameHost.get_default())
	assert_true(await _bot.use(&"terminal", func() -> bool: return _gate().is_open, 3.0))
	assert_eq(_bot.character().mode, BFCharacter.Mode.NORMAL, "can move again")


func test_multi_build() -> void:
	_data.add(&"core.block", "bridge", Vector3(5, 0, 0), {&"size": Vector3(1.6, 0.48, 1.6)})
	_data.add(&"core.block", "tower", Vector3(-5, 0, 0), {&"size": Vector3(1.6, 0.48, 1.6)})
	_data.add(&"core.multi_build", "pile", Vector3(0, 0, -2), {&"results": [&"bridge", &"tower"] as Array[StringName], &"build_seconds": 0.5})
	await _open()
	var pile: BFMultiBuild = _level.find_object(&"pile") as BFMultiBuild
	assert_false(_level.find_object(&"tower").visible)
	pile.build(1)
	assert_true(_level.find_object(&"tower").visible)
	pile.rebuild()
	assert_false(_level.find_object(&"tower").visible)
	await _bot.use(&"pile", func() -> bool: return pile.progress >= 1.0, 4.0)
	assert_true(_level.find_object(&"bridge").visible, "the first result is the default")


func test_master_build_and_crafting() -> void:
	_data.add(&"core.destructible", "crate", Vector3(3, 0, 3))
	_data.add(&"core.master_build", "big", Vector3(0, 0, -2), {&"consumes": [&"crate"] as Array[StringName], &"build_seconds": 0.5, &"opens": _opens()})
	_data.add(&"core.craft_station", "anvil", Vector3(-4, 0, 0), {&"cost": {&"core.minikit": 2} as Dictionary[StringName, int]})
	await _open()
	assert_true(await _bot.use(&"big", func() -> bool: return _gate().is_open, 4.0))
	await _bot.frames(40)
	assert_null(_level.find_object(&"crate"), "material is used up")
	var progress: BFProgress = BF.service(&"progress")
	var anvil: BFCraftStation = _level.find_object(&"anvil") as BFCraftStation
	progress.add_loot(&"core.minikit", 1)
	anvil._on_begin(_bot.character())
	assert_true(anvil.is_enabled, "not enough")
	progress.add_loot(&"core.minikit", 1)
	anvil._on_begin(_bot.character())
	assert_false(anvil.is_enabled)
	assert_eq(progress.get_loot(&"core.minikit"), 0)


func test_grapple_and_zip_line() -> void:
	_data.add(&"core.block", "ledge", Vector3(0, 0, -6), {&"size": Vector3(4, 3.84, 4)})
	_data.add(&"core.grapple_point", "hook", Vector3(0, 5.5, -4), {&"landing": Vector3(0, -1.5, -1.5)})
	_data.add(&"core.zip_line", "zip", Vector3(1, 3.84, -7), {&"end": Vector3(0, -3.7, 8)})
	await _open([&"grapple"])
	await _bot.walk_to(Vector3(0, 0, -2))
	await _bot.tap(&"special")
	assert_true(await _bot.wait_for(func() -> bool: return _bot.character().global_position.y > 3.5 and _bot.character().is_on_floor(), 4.0), "on the ledge")
	await _bot.use(&"zip", func() -> bool: return _bot.character().global_position.y < 1.0, 4.0)
	assert_lt(_bot.character().global_position.y, 1.0)


func test_lift_object_moves_and_returns() -> void:
	_data.add(&"core.lift_object", "stone", Vector3(0, 0, -4), {&"opens": _opens(), &"speed": 6.0})
	await _open([&"telekinesis"])
	var stone: BFLiftObject = _level.find_object(&"stone") as BFLiftObject
	_bot.hold(&"special", true)
	await _bot.frames(20)
	assert_gt(stone.progress, 0.1)
	_bot.hold(&"special", false)
	await _bot.frames(60)
	assert_almost_eq(stone.progress, 0.0, 0.01, "falls back")
	_bot.hold(&"special", true)
	assert_true(await _bot.wait_for(func() -> bool: return _gate().is_open, 4.0))
	assert_almost_eq(stone.position, Vector3(0, 2, -8), Vector3.ONE * 0.05)


func test_vent_needs_tiny() -> void:
	_data.add(&"core.vent", "in", Vector3(2, 0, -2), {&"exit": &"out"})
	_data.add(&"core.vent", "out", Vector3(10, 0, 10))
	await _open([&"tiny"])
	assert_true(await _bot.use(&"in", func() -> bool: return _bot.character().global_position.x > 8.0 and _bot.character().mode == BFCharacter.Mode.NORMAL, 5.0))
	assert_true(_bot.character().visual.visible)


func test_ladder_leads_up() -> void:
	_data.add(&"core.block", "wall", Vector3(0, 0, -5), {&"size": Vector3(4, 3.84, 4)})
	_data.add(&"core.ladder", "ladder", Vector3(0, 0, -3), {})
	await _open()
	await _bot.walk_to(Vector3(0, 0, -1.5), 0.2)
	_bot.steer(Vector3.FORWARD)
	assert_true(await _bot.wait_for(func() -> bool: return _bot.character().global_position.y > 3.7 and _bot.character().is_on_floor(), 6.0), "on top")


func test_swing_pole_catches() -> void:
	_data.add(&"core.swing_pole", "pole", Vector3(0, 3.2, -2), {})
	await _open()
	await _bot.walk_to(Vector3(0, 0, -0.9), 0.2)
	_bot.steer(Vector3.FORWARD)
	_bot.hold(&"jump", true)
	assert_true(await _bot.wait_for(func() -> bool: return _bot.character().mode == BFCharacter.Mode.SWING, 2.0))


func test_push_block() -> void:
	_data.add(&"core.push_block", "block", Vector3(0, 0, -3), {&"opens": _opens(), &"speed": 4.0})
	await _open()
	_bot.steer(Vector3.FORWARD)
	assert_true(await _bot.wait_for(func() -> bool: return _gate().is_open, 6.0))
	assert_almost_eq(_level.find_object(&"block").position.z, -7.0, 0.05)


func test_carry_to_slot() -> void:
	_data.add(&"core.carry_item", "battery", Vector3(2, 0, 0), {&"kind": &"battery"})
	_data.add(&"core.item_slot", "slot", Vector3(-4, 0, 0), {&"kind": &"battery", &"opens": _opens()})
	await _open()
	await _bot.use(&"battery", func() -> bool: return _bot.character().carried != null, 2.0)
	assert_not_null(_bot.character().carried)
	assert_true(await _bot.use(&"slot", func() -> bool: return _gate().is_open, 3.0))
	assert_null(_bot.character().carried)


func test_partner_can_be_sent_to_a_pad() -> void:
	_data.add(&"core.pressure_pad", "pad", Vector3(4, 0, 0), {&"opens": _opens()})
	await _open()
	await _bot.walk_to(Vector3(2.4, 0, 0), 0.3)
	await _bot.tap(&"special")
	assert_true(await _bot.wait_for(func() -> bool: return _gate().is_open, 5.0), "partner stands on the pad")
	await _bot.walk_to(Vector3(-6, 0, 0))
	assert_true(_gate().is_open, "and stays there")


func test_team_switch_gets_help() -> void:
	_data.add(&"core.buddy_switch", "team", Vector3(3, 0, 0), {&"opens": _opens(), &"seconds": 0.4})
	await _open()
	assert_true(await _bot.use(&"team", func() -> bool: return _gate().is_open, 6.0))


func test_color_and_turn_puzzles() -> void:
	_data.add(&"core.color_puzzle", "tiles", Vector3(6, 0, 6), {&"goal": PackedInt32Array([0, 1]), &"opens": _opens()})
	_data.add(&"core.turn_piece", "statue_a", Vector3(-3, 0, 0), {&"start_step": 3})
	_data.add(&"core.turn_piece", "statue_b", Vector3(-6, 0, 0), {&"start_step": 2, &"opens": _opens()})
	await _open()
	var tiles: BFColorPuzzle = _level.find_object(&"tiles") as BFColorPuzzle
	for index: int in 2:
		for turn: int in 3:
			if tiles.state[index] != tiles.goal[index]:
				tiles.step(index)
	assert_true(tiles.is_solved)
	_gate().close()
	for name: StringName in [&"statue_a", &"statue_b", &"statue_b"] as Array[StringName]:
		(_level.find_object(name) as BFTurnPiece)._on_begin(_bot.character())
	assert_true(_gate().is_open)


func test_swap_pad_gives_an_outfit() -> void:
	_data.add(&"core.swap_pad", "pad", Vector3(2, 0, 0), {&"variant": &"diver"})
	BFTestLevel.character(&"t_pal")
	var hero: BFCharacterDef = BFTestLevel.character(&"t_hero")
	var suit: BFCharacterVariant = BFCharacterVariant.new()
	suit.id = &"diver"
	suit.tags = [&"dive"]
	hero.variants = [suit]
	_level = BFTestLevel.open(get_tree(), _data, CAST)
	await _bot.frames(20)
	assert_false(_bot.character().has_tag(&"dive"))
	assert_true(await _bot.use(&"pad", func() -> bool: return _bot.character().has_tag(&"dive"), 2.0))


func test_shoot_target_and_abilities() -> void:
	_data.add(&"core.shoot_target", "target", Vector3(0, 0.5, -6), {&"opens": _opens()})
	_data.add(&"core.destructible", "gold", Vector3(6, 0, 0), {&"kind": "gold"})
	var laser: BFBeamAbility = BFBeamAbility.new()
	laser.grants_tags = [&"laser"]
	await _open([], [laser])
	_bot.character().facing = Vector3.FORWARD
	_bot.hold(&"special", true)
	assert_true(await _bot.wait_for(func() -> bool: return _gate().is_open, 3.0))
	_bot.hold(&"special", false)
	await _bot.frames(5)
	await _bot.walk_to(Vector3(2, 0, 0), 0.4)
	_bot.character().facing = Vector3.RIGHT
	_bot.hold(&"special", true)
	assert_true(await _bot.wait_for(func() -> bool: return _level.find_object(&"gold") == null, 3.0), "laser cuts gold")


func test_hazard_immunity_and_ice() -> void:
	_data.add(&"core.hazard", "fire", Vector3(4, 0, 0), {&"strength": 1})
	await _open()
	var who: BFCharacter = _bot.character()
	who.global_position = Vector3(4, 0.1, 0)
	await _bot.frames(5)
	assert_lt(who.health, who.def.max_hearts * 2)
	who.health = 8
	who.invulnerable_time = 0.0
	who.extra_tags.append(&"immune_fire")
	who.global_position = Vector3(4, 0.1, 0)
	await _bot.frames(10)
	assert_eq(who.health, 8)
	var fire: BFHazard = _level.find_object(&"fire") as BFHazard
	fire._hurtbox.receive(BFHit.make(who, 1, [&"ice"] as Array[StringName]))
	assert_false(fire.is_enabled)


func test_water_swim_and_freeze() -> void:
	_data.objects.clear()
	_data.add(&"core.block", "ground", Vector3(0, -3.48, 0), {&"size": Vector3(40, 0.48, 40)})
	_data.add(&"core.start", "start", Vector3(0, 0, 0))
	_data.add(&"core.water", "lake", Vector3(0, 0, 0), {&"size": Vector3(20, 3, 20), &"frozen_seconds": 0.0})
	await _open()
	assert_true(await _bot.wait_for(func() -> bool: return _bot.character().mode == BFCharacter.Mode.SWIM, 3.0))
	var lake: BFWater = _level.find_object(&"lake") as BFWater
	_bot.character().global_position = Vector3(0, 1, 0)
	lake.freeze()
	await _bot.frames(60)
	assert_eq(_bot.character().mode, BFCharacter.Mode.NORMAL)
	assert_gt(_bot.character().global_position.y, -0.3, "stands on the ice")


func test_hidden_objects_need_sight() -> void:
	_data.add(&"core.destructible", "ghost", Vector3(3, 0, 0))
	_data.add(&"core.hidden", "veil", Vector3(3, 0, 0), {&"targets": [&"ghost"] as Array[StringName]})
	await _open()
	assert_false(_level.find_object(&"ghost").visible)
	_bot.character().extra_tags.append(&"see_invisible")
	await _bot.frames(5)
	assert_true(_level.find_object(&"ghost").visible)


func test_fear_zone_stops_only_scared_characters() -> void:
	_data.add(&"core.fear_zone", "snakes", Vector3(0, 0, -5), {&"size": Vector3(8, 3, 4)})
	BFTestLevel.character(&"t_pal")
	BFTestLevel.character(&"t_hero").fears = [&"snakes"]
	_level = BFTestLevel.open(get_tree(), _data, CAST)
	await _bot.frames(20)
	await _bot.walk_to(Vector3(0, 0, -5), 0.5, 2.0)
	assert_gt(_bot.character().global_position.z, -3.2)
	_bot.character().extra_tags.append(&"fearless")
	assert_true(await _bot.walk_to(Vector3(0, 0, -5), 0.5, 3.0))


func test_trigger_and_tag_door() -> void:
	_data.add(&"core.trigger", "area", Vector3(5, 0, 0), {&"opens": _opens()})
	_data.add(&"core.tag_door", "door", Vector3(0, 0, -6), {&"required": BFTagRequirement.all([&"magic"] as Array[StringName])})
	await _open()
	await _bot.walk_to(Vector3(0, 0, -4.5))
	var door: BFTagDoor = _level.find_object(&"door") as BFTagDoor
	assert_false(door.is_open)
	_bot.character().extra_tags.append(&"magic")
	await _bot.frames(5)
	assert_true(door.is_open)
	await _bot.walk_to(Vector3(5, 0, 0))
	assert_true(_gate().is_open)


func test_tool_wheel_changes_the_ability_but_keeps_all_tags() -> void:
	var fire: BFProjectileAbility = BFProjectileAbility.new()
	fire.grants_tags = [&"heat"]
	var ice: BFProjectileAbility = BFProjectileAbility.new()
	ice.grants_tags = [&"ice"]
	BFTestLevel.character(&"t_pal")
	BFTestLevel.character(&"t_hero").wheel = [fire, ice]
	_level = BFTestLevel.open(get_tree(), _data, CAST)
	await _bot.frames(10)
	var who: BFCharacter = _bot.character()
	assert_eq(who.abilities[0].grants_tags, [&"heat"] as Array[StringName])
	who.select_wheel(1)
	assert_eq(who.abilities[0].grants_tags, [&"ice"] as Array[StringName])
	assert_true(who.has_tag(&"heat") and who.has_tag(&"ice"))


func test_shapeshift_and_back() -> void:
	var shift: BFShapeshiftAbility = BFShapeshiftAbility.new()
	shift.target = &"t_pal"
	await _open([], [shift], [&"tiny"])
	await _bot.tap(&"special")
	assert_eq(_bot.character().def.id, &"t_pal")
	await _bot.frames(40)
	await _bot.tap(&"special")
	assert_eq(_bot.character().def.id, &"t_hero")


func test_prop_without_a_damage_type_hurts() -> void:
	_data.add(&"core.prop", "spikes", Vector3(8, 0, 0), {&"prop": "res://game/props/wooden_crate.tres", &"touch_damage": 1})
	await _open()
	var hero: BFCharacter = _bot.character()
	var health: int = hero.health
	hero.global_position = _level.find_object(&"spikes").global_position + Vector3(0.0, 0.1, 0.7)
	assert_true(await _bot.wait_for(func() -> bool: return hero.health < health, 2.0))
