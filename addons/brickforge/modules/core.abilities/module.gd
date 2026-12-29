@tool
extends BFModule

## id, name, color, description
const TAGS: Array[Array] = [
	["force", "Force", "6ab0ff", "Moves glowing objects from a distance."],
	["force_dark", "Dark Force", "ff4040", "Moves red glowing objects."],
	["laser", "Laser", "ffd23c", "Cuts golden objects."],
	["heat", "Heat", "ff7a1a", "Melts and burns."],
	["ice", "Ice", "9fe8ff", "Freezes water and puts out fire."],
	["electric", "Electric", "ffe95a", "Charges machines."],
	["explosive", "Explosive", "c0c6d0", "Destroys silver objects."],
	["grapple", "Grapple", "ff9d3c", "Uses orange grapple points."],
	["fly", "Fly", "8fd0ff", "Flies freely."],
	["double_jump", "Double Jump", "9bd66b", "Jumps again in the air."],
	["high_jump", "High Jump", "7bd68b", "Jumps very high."],
	["super_strength", "Super Strength", "58b044", "Smashes cracked walls and pulls heavy objects."],
	["telekinesis", "Telekinesis", "b88cff", "Moves objects by thought."],
	["hack_terminal", "Hacker", "38d6c0", "Uses computer terminals."],
	["protocol_translate", "Translator", "e8c45a", "Reads foreign panels."],
	["dig", "Dig", "b08050", "Digs in loose ground."],
	["magic", "Magic", "c06cff", "Changes magical objects."],
	["spell_wheel", "Spell Wheel", "a060ff", "Chooses between spells."],
	["tiny", "Tiny", "ffb0d0", "Fits through small vents."],
	["swim", "Swim", "4aa8ff", "Swims well."],
	["dive", "Dive", "2a78d8", "Dives under water."],
	["climb_wall", "Wall Climb", "a0c060", "Climbs special walls."],
	["wall_jump", "Wall Jump", "c0d060", "Jumps between walls."],
	["see_invisible", "True Sight", "e0f0ff", "Sees hidden objects."],
	["x_ray", "X-Ray", "80ffb0", "Sees through panels."],
	["sonar", "Sonar", "60c0ff", "Finds hidden things by sound."],
	["scholar", "Scholar", "e0d0a0", "Understands old writings."],
	["fix", "Fix", "ffc040", "Repairs broken machines."],
	["fearless", "Fearless", "ff6060", "Is not scared of anything."],
	["immune_toxic", "Toxin Proof", "90e040", "Walks through toxic areas."],
	["immune_fire", "Fire Proof", "ff9050", "Walks through fire."],
	["glide", "Glide", "a0e0e0", "Falls slowly."],
	["buddy_up", "Buddy Up", "ffd080", "Joins forces with a partner."],
	["big_fig", "Big Figure", "80a060", "Is large and strong."],
	["stealth", "Stealth", "708090", "Is not seen by cameras."],
	["shapeshift", "Shapeshift", "60d0a0", "Takes another form."],
	["summon_vehicle", "Summon Vehicle", "d0d0ff", "Calls a vehicle."],
	["access_hero", "Hero Access", "4080ff", "Opens hero panels."],
	["access_villain", "Villain Access", "d03050", "Opens villain panels."],
]


func _register(api: BFApi) -> void:
	for tag: Array in TAGS:
		var item: BFAbilityTag = BFAbilityTag.make(StringName(str(tag[0])), str(tag[1]), Color(str(tag[2])), str(tag[3]))
		api.registry.register(&"ability_tags", item.id, item)
		api.content.add(&"ability_tags", item)
	for entry: Array in [
		["core.projectile", BFProjectileAbility], ["core.beam", BFBeamAbility], ["core.blast", BFBlastAbility], ["core.gadget", BFGadgetAbility],
		["core.push", BFPushAbility], ["core.scan", BFScanAbility], ["core.shapeshift", BFShapeshiftAbility], ["core.summon", BFSummonAbility],
		["core.dash", BFDashAbility],
	]:
		api.registry.register(&"abilities", StringName(str(entry[0])), entry[1])
