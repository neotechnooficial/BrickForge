@tool
class_name BFAbilityPresets
extends RefCounted
## Ready-made abilities and ways of moving for the "Add" menu of the Character Editor.


## Tells property panels what can be added to a list of abilities.
static func install() -> void:
	BFPropertyPanel.resource_choices[&"BFAbility"] = get_choices
	BFPropertyPanel.resource_choices[&"BFMoveMode"] = get_move_mode_choices


## [[name, function that makes the ability], ...]
static func get_choices() -> Array:
	var result: Array = []
	for entry: Array in [
		["Laser blaster", BFProjectileAbility, {&"grants_tags": [&"laser"], &"color": Color("ff4030"), &"speed": 24.0}],
		["Arrows", BFProjectileAbility, {&"color": Color("8a5a2a"), &"gravity_scale": 0.25, &"cooldown": 0.5}],
		["Fire ball", BFProjectileAbility, {&"grants_tags": [&"heat"], &"color": Color("ff8a20"), &"size": 0.22}],
		["Ice ball", BFProjectileAbility, {&"grants_tags": [&"ice"], &"color": Color("9fe8ff"), &"size": 0.2}],
		["Bomb", BFProjectileAbility, {&"grants_tags": [&"explosive"], &"color": Color("30343c"), &"size": 0.2, &"gravity_scale": 1.0, &"speed": 9.0, &"blast_radius": 2.2, &"damage": 2, &"cooldown": 0.8}],
		["Magic bolt", BFProjectileAbility, {&"grants_tags": [&"magic"], &"color": Color("c06cff"), &"sound": &"magic"}],
		["Heat beam", BFBeamAbility, {&"grants_tags": [&"heat"], &"color": Color("ff7a1a")}],
		["Laser cutter", BFBeamAbility, {&"grants_tags": [&"laser"], &"color": Color("ff3030")}],
		["Freeze beam", BFBeamAbility, {&"grants_tags": [&"ice"], &"color": Color("a0f0ff")}],
		["Lightning", BFBeamAbility, {&"grants_tags": [&"electric"], &"color": Color("ffe95a")}],
		["Ground pound", BFBlastAbility, {&"grants_tags": [&"super_strength"]}],
		["Magic burst", BFBlastAbility, {&"grants_tags": [&"magic"], &"color": Color("c06cff"), &"animation": &"cast"}],
		["Telekinetic push", BFPushAbility, {&"grants_tags": [&"telekinesis"]}],
		["Force push", BFPushAbility, {&"grants_tags": [&"force"], &"color": Color("6ab0ff")}],
		["Dash", BFDashAbility, {&"input_action": &"special_alt"}],
		["True sight", BFScanAbility, {&"grants_tags": [&"see_invisible"], &"input_action": &"special_alt"}],
		["Shapeshift", BFShapeshiftAbility, {&"grants_tags": [&"shapeshift"], &"input_action": &"special_alt"}],
		["Summon vehicle", BFSummonAbility, {&"grants_tags": [&"summon_vehicle"], &"input_action": &"special_alt"}],
		["Grapple hook", BFGadgetAbility, {&"grants_tags": [&"grapple"]}],
		["Jet pack (fly)", BFGadgetAbility, {&"grants_tags": [&"fly"]}],
		["Glider", BFGadgetAbility, {&"grants_tags": [&"glide"]}],
		["Double jump", BFGadgetAbility, {&"grants_tags": [&"double_jump"]}],
		["Shovel (dig)", BFGadgetAbility, {&"grants_tags": [&"dig"]}],
	]:
		result.append([entry[0], _make.bind(entry[1], str(entry[0]), entry[2])])
	for id: StringName in BF.api.content.get_ids(&"abilities"):
		var saved: BFAbility = BF.api.content.get_item(&"abilities", id) as BFAbility
		result.append([saved.display_name, func() -> Resource: return saved.duplicate(true)])
	# Kinds registered by modules, without settings.
	for id: StringName in BF.api.registry.get_ids(&"abilities"):
		if not String(id).begins_with("core."):
			var script: GDScript = BF.api.registry.get_entry(&"abilities", id)
			var sample: BFAbility = script.new()
			result.append([sample.display_name if not sample.display_name.is_empty() else String(id), _make.bind(script, sample.display_name, {})])
	return result


## Registered ways of moving: [[name, function that makes it], ...]
static func get_move_mode_choices() -> Array:
	var result: Array = []
	for id: StringName in BF.api.registry.get_ids(&"move_modes"):
		var script: GDScript = BF.api.registry.get_entry(&"move_modes", id)
		var sample: BFMoveMode = script.new()
		var title: String = sample.display_name if not sample.display_name.is_empty() else String(id)
		result.append([title, func() -> Resource:
			var mode: BFMoveMode = script.new()
			if mode.id.is_empty():
				mode.id = StringName(BFEditorUI.to_id(title))
			mode.display_name = title
			return mode])
	return result


static func _make(script: GDScript, title: String, values: Dictionary) -> Resource:
	var ability: BFAbility = script.new()
	for key: StringName in values:
		if key == &"grants_tags":
			ability.grants_tags.assign(values[key] as Array)
		else:
			ability.set(key, values[key])
	if ability.id.is_empty():
		ability.id = StringName(BFEditorUI.to_id(title))
	if ability.display_name.is_empty():
		ability.display_name = title
	return ability
