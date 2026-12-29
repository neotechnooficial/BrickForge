@tool
extends BFModule


func _register(api: BFApi) -> void:
	api.events.declare(&"interactable_activated", {&"interactable": TYPE_OBJECT, &"character": TYPE_OBJECT})
	api.events.declare(&"interactable_refused", {&"interactable": TYPE_OBJECT, &"character": TYPE_OBJECT})
	api.events.declare(&"object_destroyed", {&"object": TYPE_OBJECT, &"character": TYPE_OBJECT})
	api.events.declare(&"build_completed", {&"pile": TYPE_OBJECT, &"character": TYPE_OBJECT})
	api.objects.register(&"core.block", "Block", "Building", BFBlock)
	api.objects.register(&"core.door", "Door", "Building", BFBlock, {
		&"size": Vector3(2.4, 2.88, 0.4), &"color": Color("7a5230"), &"show_studs": false, &"move_offset": Vector3(0.0, -2.9, 0.0), &"move_seconds": 1.2,
	})
	api.objects.register(&"core.destructible", "Breakable Object", "Objects", BFDestructible)
	api.objects.register(&"core.build_pile", "Build Pile", "Objects", BFBuildPile)
	api.objects.register(&"core.prop", "Prop", "Building", BFPropObject)
	_register_puzzles(api.objects)
	_register_areas(api.objects)


static func _tags(all_of: Array[StringName], buddies: int = 1) -> BFTagRequirement:
	var result: BFTagRequirement = BFTagRequirement.all(all_of)
	result.buddy_count = buddies
	return result


func _register_puzzles(objects: BFObjectsApi) -> void:
	objects.register(&"core.multi_build", "Multi-Build", "Building Puzzles", BFMultiBuild)
	objects.register(&"core.master_build", "Master Build", "Building Puzzles", BFMasterBuild)
	objects.register(&"core.instruction_build", "Timed Instructions", "Building Puzzles", BFInstructionBuild)
	objects.register(&"core.craft_station", "Crafting Station", "Building Puzzles", BFCraftStation)
	objects.register(&"core.lever", "Lever", "Switches", BFLever)
	objects.register(&"core.pressure_pad", "Pressure Pad", "Switches", BFPressurePad)
	objects.register(&"core.shoot_target", "Target", "Switches", BFShootTarget)
	objects.register(&"core.push_block", "Push Block", "Switches", BFPushBlock)
	objects.register(&"core.carry_item", "Carried Item", "Switches", BFCarryItem)
	objects.register(&"core.item_slot", "Item Slot", "Switches", BFItemSlot)
	objects.register(&"core.color_puzzle", "Color Puzzle", "Switches", BFColorPuzzle)
	objects.register(&"core.turn_piece", "Turning Piece", "Switches", BFTurnPiece)
	objects.register(&"core.tag_door", "Ability Door", "Building", BFTagDoor, {
		&"size": Vector3(2.4, 2.88, 0.4), &"color": Color("5b3a8c"), &"show_studs": false, &"move_offset": Vector3(0.0, -2.9, 0.0), &"move_seconds": 0.8,
	})
	objects.register(&"core.terminal", "Terminal", "Abilities", BFTerminal, {&"required": _tags([&"hack_terminal"])})
	objects.register(&"core.translate_panel", "Translation Panel", "Abilities", BFTerminal, {
		&"required": _tags([&"protocol_translate"]), &"minigame": "core.symbols", &"color": Color("c9a227"),
	})
	objects.register(&"core.scholar_tablet", "Ancient Tablet", "Abilities", BFTerminal, {
		&"required": _tags([&"scholar"]), &"minigame": "core.symbols", &"color": Color("b89a6a"),
	})
	objects.register(&"core.hero_panel", "Hero Panel", "Abilities", BFTerminal, {
		&"required": _tags([&"access_hero"]), &"minigame": "none", &"color": Color("4080ff"),
	})
	objects.register(&"core.villain_panel", "Villain Panel", "Abilities", BFTerminal, {
		&"required": _tags([&"access_villain"]), &"minigame": "none", &"color": Color("d03050"),
	})
	objects.register(&"core.grapple_point", "Grapple Point", "Abilities", BFGrapplePoint, {&"required": _tags([&"grapple"])})
	objects.register(&"core.lift_object", "Lift Object", "Abilities", BFLiftObject, {&"required": _tags([&"telekinesis"])})
	objects.register(&"core.force_object", "Force Object", "Abilities", BFLiftObject, {&"required": _tags([&"force"])})
	objects.register(&"core.dark_force_object", "Dark Force Object", "Abilities", BFLiftObject, {
		&"required": _tags([&"force_dark"]), &"glow": Color("ff4040"), &"color": Color("3a2a30"),
	})
	objects.register(&"core.magic_object", "Magic Object", "Abilities", BFLiftObject, {&"required": _tags([&"magic"]), &"glow": Color("c06cff")})
	objects.register(&"core.dig_spot", "Dig Spot", "Abilities", BFHoldSwitch, {
		&"required": _tags([&"dig"]), &"size": Vector3(1.2, 0.32, 1.2), &"color": Color("7a5a38"), &"animation": "dig", &"breaks": true, &"studs": 500,
	})
	objects.register(&"core.repair_spot", "Broken Machine", "Abilities", BFHoldSwitch, {&"required": _tags([&"fix"]), &"seconds": 2.0})
	objects.register(&"core.charge_box", "Charge Box", "Abilities", BFHoldSwitch, {&"required": _tags([&"electric"]), &"color": Color("ffe95a")})
	objects.register(&"core.strong_handle", "Heavy Handle", "Abilities", BFHoldSwitch, {
		&"required": _tags([&"super_strength"]), &"color": Color("58b044"), &"animation": "push", &"breaks": true,
	})
	objects.register(&"core.buddy_switch", "Team Switch", "Abilities", BFHoldSwitch, {&"required": _tags([], 2), &"color": Color("ffd080")})
	objects.register(&"core.vent", "Vent", "Abilities", BFVent, {&"required": _tags([&"tiny"])})
	objects.register(&"core.swap_pad", "Outfit Pad", "Abilities", BFSwapPad)
	objects.register(&"core.hidden", "Hidden Objects", "Abilities", BFHidden)
	objects.register(&"core.climb_wall", "Climbing Wall", "Movement", BFClimbSurface, {&"required": _tags([&"climb_wall"]), &"size": Vector2(2.0, 4.8)})
	objects.register(&"core.ladder", "Ladder", "Movement", BFClimbSurface)
	objects.register(&"core.swing_pole", "Swing Pole", "Movement", BFSwingPole)
	objects.register(&"core.zip_line", "Zip Line", "Movement", BFZipLine)


func _register_areas(objects: BFObjectsApi) -> void:
	objects.register(&"core.hazard", "Hazard", "Areas", BFHazard)
	objects.register(&"core.water", "Water", "Areas", BFWater)
	objects.register(&"core.fear_zone", "Fear Zone", "Areas", BFFearZone)
	objects.register(&"core.trigger", "Trigger Area", "Areas", BFTrigger)
	objects.register(&"core.kill_zone", "Kill Zone", "Areas", BFKillZone)
	objects.register(&"core.camera_zone", "Camera Zone", "Areas", BFCameraZone)
	objects.register(&"core.scene", "Scene or Model", "Scenery", BFSceneObject)
	objects.register(&"core.terrain", "Terrain", "Scenery", BFTerrain)
