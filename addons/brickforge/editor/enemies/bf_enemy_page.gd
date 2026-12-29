@tool
class_name BFEnemyPage
extends BFFighterPage
## Makes enemies: behavior, fighting, helpers and rewards.

const EXPLANATIONS: Dictionary[StringName, String] = {
	&"core.melee": "Runs to heroes and strikes after a short warning.",
	&"core.ranged": "Keeps its distance and shoots.",
	&"core.shielded": "Hides behind a shield. Go around it or break the guard.",
	&"core.flying": "Hovers and swoops down, or shoots with its ability.",
	&"core.swarm": "Small and quick. Use many of them.",
	&"core.turret": "Stands still and fires three shots.",
	&"core.spawner": "Stays away and calls helpers.",
	&"core.mini_boss": "Uses the attacks below, one after the other.",
}

var _rules: VBoxContainer = VBoxContainer.new()
var _reward: VBoxContainer = VBoxContainer.new()


func _ready() -> void:
	_suggest.extra[&"behavior"] = func() -> PackedStringArray: return PackedStringArray(BF.api.registry.get_ids(&"enemy_behaviors"))
	setup_fighter(&"enemies", "enemy", [["Fighting", _rules], ["Reward", _reward]])


func _make_new() -> Resource:
	return BFEnemyDef.new()


func get_def() -> BFEnemyDef:
	return item as BFEnemyDef


func _refresh_tabs() -> void:
	BFEditorUI.clear(_rules)
	var def: BFEnemyDef = get_def()
	make_panel(_rules, def, [], [&"display_name", &"group", &"behavior"] as Array[StringName])
	_rules.add_child(BFEditorUI.label(EXPLANATIONS.get(def.behavior, "This behavior comes from a module."), true))
	var hidden: Array[StringName] = [&"id", &"display_name", &"group", &"figure", &"behavior", &"studs", &"heart_chance", &"loot"]
	if def.behavior not in [&"core.ranged", &"core.turret", &"core.flying"] and String(def.behavior).begins_with("core."):
		hidden.append_array([&"shoot_distance", &"shot_color", &"shot_speed"])
	if def.behavior != &"core.mini_boss" and String(def.behavior).begins_with("core."):
		hidden.append(&"attacks")
	if def.behavior != &"core.spawner" and String(def.behavior).begins_with("core."):
		hidden.append_array([&"minion", &"max_minions", &"minion_seconds"])
	make_panel(_rules, def, hidden)
	BFEditorUI.clear(_reward)
	make_panel(_reward, def, [], [&"studs", &"heart_chance", &"loot"] as Array[StringName])
