@tool
class_name BFEconomyReport
extends RefCounted
## Counts what the levels of a project give and finds mistakes.

class Row:
	extends RefCounted
	var level: BFLevelDef
	var studs: int = 0
	var found: Dictionary[StringName, int] = {}
	var gold_bricks: Dictionary[String, int] = {}


var rows: Array[Row] = []
var problems: PackedStringArray = PackedStringArray()


static func make() -> BFEconomyReport:
	var report: BFEconomyReport = BFEconomyReport.new()
	for id: StringName in BF.api.content.get_ids(&"levels"):
		report._add_level(BF.api.content.get_item(&"levels", id) as BFLevelDef)
	report.rows.sort_custom(func(a: Row, b: Row) -> bool: return a.level.order < b.level.order)
	report._check_unlocks()
	return report


func _add_level(def: BFLevelDef) -> void:
	var row: Row = Row.new()
	row.level = def
	for path: String in def.sections:
		var section: BFLevelData = load(path) as BFLevelData if ResourceLoader.exists(path) else null
		if section == null:
			continue
		for object: BFObjectData in section.objects:
			if BF.api.objects.get_type(object.type) == null:
				continue
			var node: BFLevelObject = BF.api.objects.instantiate(object)
			var info: BFSolveInfo = BFSolveInfo.new()
			# Only objects that can give something. Others describe places and need the scene tree.
			if [&"studs", &"type_id", &"contains", &"reward_studs"].any(func(key: StringName) -> bool: return node.get(key) != null) or node is BFStudTrail:
				node.describe_for_solver(info)
			node.free()
			row.studs += info.studs
			if not info.collectible.is_empty():
				row.found[info.collectible] = row.found.get(info.collectible, 0) + 1
	row.gold_bricks = {
		"story": def.gold_bricks_for_story, "studs": def.gold_bricks_for_studs if def.stud_target > 0 else 0,
		"challenges": def.challenges.size() * BFEconomySettings.get_current().gold_for_each_challenge, "found": row.found.get(&"core.gold_brick", 0), "sets": 0,
	}
	for id: StringName in row.found:
		var type: BFCollectibleType = BFCollectibleType.find(id)
		if type != null and (id != &"core.minikit" or row.found[id] >= def.minikit_total):
			row.gold_bricks["sets"] += type.gold_bricks_when_complete
	rows.append(row)
	if def.stud_target > row.studs:
		problems.append("%s: the stud target is %s, but only %s studs are placed." % [def.display_name, BFBinding.group_digits(def.stud_target), BFBinding.group_digits(row.studs)])
	if def.minikit_total != row.found.get(&"core.minikit", 0):
		problems.append("%s: %d %s expected, %d placed." % [def.display_name, def.minikit_total, BFCollectibleType.find(&"core.minikit").plural_name, row.found.get(&"core.minikit", 0)])


func get_gold_total() -> int:
	var total: int = 0
	for row: Row in rows:
		for amount: int in row.gold_bricks.values():
			total += amount
	return total


func _check_unlocks() -> void:
	var rewards: Array[StringName] = BFProgress.get_placed_rewards()
	for category: StringName in [&"characters", &"vehicles", &"extras", &"levels"] as Array[StringName]:
		for id: StringName in BFProgress.list_ids(category):
			var item: Resource = BF.api.content.get_item(category, id)
			var rule: BFUnlockRule = item.get(&"unlock")
			# Extras without a red brick in this project are simply not used.
			if rule == null or (category == &"extras" and item.resource_path.is_empty()):
				continue
			var title: String = str(item.get(&"display_name"))
			if rule.kind == BFUnlockRule.Kind.TOKEN and id not in rewards:
				problems.append("%s: no token or red brick for it is placed in any level." % title)
			elif rule.kind in [BFUnlockRule.Kind.STORY, BFUnlockRule.Kind.MINIKIT] and not BF.api.content.has_item(&"levels", rule.level):
				problems.append("%s: the level '%s' of its unlock rule does not exist." % [title, rule.level])
			elif rule.kind == BFUnlockRule.Kind.GOLD_BRICKS and rule.amount > get_gold_total():
				problems.append("%s: needs %d gold bricks, the levels give %d." % [title, rule.amount, get_gold_total()])
	for reward: StringName in rewards:
		if not (BF.api.content.has_item(&"characters", reward) or BF.api.content.has_item(&"vehicles", reward) or BF.api.content.has_item(&"extras", reward)):
			problems.append("A collectible gives '%s', which does not exist." % reward)
