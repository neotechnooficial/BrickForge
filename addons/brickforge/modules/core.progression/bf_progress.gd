@tool
class_name BFProgress
extends RefCounted
## Everything the player has achieved. Service "progress"; data lives in the save section "core.progression".

const SECTION: StringName = &"core.progression"
const VERSION: int = 1


static func make_default_save() -> Dictionary:
	return {
		"studs": 0, "levels": {}, "characters": [], "vehicles": [], "tokens": [], "purchases": [],
		"red_bricks": [], "active_extras": [], "flags": {}, "gold_brick_keys": [], "play_seconds": 0.0, "loot": {}, "variables": {},
		"open_levels": [], "extras": [], "custom_characters": {}, "super_story": {}, "maps": [], "hints": [], "codes": [], "quests": {}, "worlds": [],
	}


func data() -> Dictionary:
	return BF.api.save.get_section(SECTION)


func get_studs() -> int:
	return data()["studs"]


func add_studs(value: int) -> void:
	data()["studs"] = maxi(get_studs() + value, 0)


## Record of a level. Changes are saved.
func get_level(id: StringName) -> Dictionary:
	var levels: Dictionary = data()["levels"]
	return levels.get_or_add(String(id), {
		"story": false, "free_play": false, "stud_meter": false, "found": {}, "challenges": [], "best_studs": 0,
	})


func prepare_session(session: BFSession) -> void:
	var found: Dictionary = get_level(session.level_id)["found"]
	for type: String in found:
		session.found_before[StringName(type)] = (found[type] as Array).duplicate()


## Stores the result of a run and returns a summary for the results screen.
func finish_level(def: BFLevelDef, session: BFSession) -> Dictionary:
	var record: Dictionary = get_level(def.id)
	var gold_before: int = get_gold_bricks()
	var first_time: bool = not record["story"]
	if session.is_free_play:
		record["free_play"] = true
	else:
		record["story"] = true
	add_studs(session.studs)
	record["best_studs"] = maxi(int(record["best_studs"]), session.studs)
	if def.stud_target > 0 and session.studs >= def.stud_target:
		record["stud_meter"] = true
	var found: Dictionary = record["found"]
	for type: StringName in session.found:
		var keys: Array = found.get_or_add(String(type), [])
		for key: String in session.found[type]:
			if key not in keys:
				keys.append(key)
	var new_challenges: int = 0
	for challenge: String in session.challenges:
		if challenge not in (record["challenges"] as Array):
			(record["challenges"] as Array).append(challenge)
			new_challenges += 1
	var unlocked: Array[StringName] = []
	if first_time and not session.is_free_play:
		for id: StringName in def.story_cast + def.unlock_characters:
			if unlock_character(id):
				unlocked.append(id)
	var unlocked_items: Array[String] = check_unlocks()
	for id: StringName in unlocked:
		unlocked_items.push_front((BF.api.content.get_item(&"characters", id) as BFCharacterDef).display_name)
	var result: Dictionary = {
		&"level": def.id, &"name": def.display_name, &"studs": session.studs, &"stud_target": def.stud_target,
		&"stud_meter": record["stud_meter"], &"minikits": session.get_count(&"core.minikit"),
		&"minikit_total": session.get_total(&"core.minikit"), &"gold_bricks": get_gold_bricks() - gold_before,
		&"unlocked": unlocked, &"free_play": session.is_free_play, &"seconds": session.seconds, &"challenges": new_challenges, &"unlocked_names": unlocked_items,
	}
	if BF.api.save.current_slot >= 0:
		BF.api.save.save_game()
	return result


## Works for everything with an unlock rule: "characters", "vehicles", "levels" and "extras".
func is_unlocked(category: StringName, id: StringName) -> bool:
	var item: Resource = BF.api.content.get_item(category, id)
	if item == null:
		return false
	var rule: BFUnlockRule = item.get(&"unlock")
	return String(id) in _get_list(category) or (rule != null and rule.kind == BFUnlockRule.Kind.START)


## "levels" already holds the results, so opened levels have their own list.
func _get_list(category: StringName) -> Array:
	return data().get_or_add("open_levels" if category == &"levels" else String(category), [])


func unlock(category: StringName, id: StringName) -> bool:
	if is_unlocked(category, id):
		return false
	_get_list(category).append(String(id))
	if category == &"characters":
		BF.api.events.emit(&"character_unlocked", {&"id": id})
	else:
		BF.api.events.emit(&"item_unlocked", {&"category": category, &"id": id})
	return true


func get_unlocked(category: StringName) -> Array[StringName]:
	var result: Array[StringName] = []
	for id: StringName in list_ids(category):
		if is_unlocked(category, id):
			result.append(id)
	return result


func is_character_unlocked(id: StringName) -> bool:
	return is_unlocked(&"characters", id)


func unlock_character(id: StringName) -> bool:
	return unlock(&"characters", id)


## Content that players can own. People who only live in a world are left out.
static func list_ids(category: StringName) -> Array[StringName]:
	var ids: Array[StringName] = BF.api.content.get_ids(category)
	if category == &"characters":
		ids = ids.filter(func(id: StringName) -> bool: return (BF.api.content.get_item(category, id) as BFCharacterDef).is_playable)
	return ids


func get_unlocked_characters() -> Array[StringName]:
	return get_unlocked(&"characters")


## Story levels in the order they are played.
static func get_story_levels() -> Array[StringName]:
	var defs: Array[BFLevelDef] = []
	for id: StringName in BF.api.content.get_ids(&"levels"):
		var def: BFLevelDef = BF.api.content.get_item(&"levels", id) as BFLevelDef
		if not def.is_bonus and def.unlock.kind != BFUnlockRule.Kind.CUSTOM:
			defs.append(def)
	defs.sort_custom(func(first: BFLevelDef, second: BFLevelDef) -> bool: return first.order < second.order)
	var result: Array[StringName] = []
	for def: BFLevelDef in defs:
		result.append(def.id)
	return result


func get_found_count(level_id: StringName, type_id: StringName) -> int:
	if not (data()["levels"] as Dictionary).has(String(level_id)):
		return 0
	return ((get_level(level_id)["found"] as Dictionary).get(String(type_id), []) as Array).size()


static func get_total(def: BFLevelDef, type_id: StringName) -> int:
	return def.minikit_total if type_id == &"core.minikit" else int(def.collectible_totals.get(type_id, 0))


## Gold bricks by where they came from.
func get_gold_brick_sources() -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {"story": 0, "studs": 0, "sets": 0, "found": 0, "challenges": 0, "other": (data()["gold_brick_keys"] as Array).size()}
	for id: StringName in BF.api.content.get_ids(&"levels"):
		if not (data()["levels"] as Dictionary).has(String(id)):
			continue
		var def: BFLevelDef = BF.api.content.get_item(&"levels", id) as BFLevelDef
		var record: Dictionary = get_level(id)
		if record["story"]:
			result["story"] += def.gold_bricks_for_story
		if record["stud_meter"]:
			result["studs"] += def.gold_bricks_for_studs
		result["challenges"] += (record["challenges"] as Array).size() * BFEconomySettings.get_current().gold_for_each_challenge
		result["found"] += get_found_count(id, &"core.gold_brick")
		for type_id: StringName in BF.api.content.get_ids(&"collectible_types"):
			var type: BFCollectibleType = BFCollectibleType.find(type_id)
			var total: int = get_total(def, type_id)
			if type.gold_bricks_when_complete > 0 and total > 0 and get_found_count(id, type_id) >= total:
				result["sets"] += type.gold_bricks_when_complete
	return result


func get_gold_bricks() -> int:
	var total: int = 0
	for amount: int in get_gold_brick_sources().values():
		total += amount
	return total


## For quests, races and other sources. Every key counts once.
func add_gold_brick(key: String) -> bool:
	var keys: Array = data()["gold_brick_keys"]
	if key in keys:
		return false
	keys.append(key)
	check_unlocks()
	return true


# --- Tokens, shop and codes --------------------------------------------------------------------

func add_token(id: StringName) -> void:
	if not id.is_empty() and String(id) not in (data()["tokens"] as Array):
		(data()["tokens"] as Array).append(String(id))


func add_red_brick(id: StringName) -> void:
	if not id.is_empty() and String(id) not in (data()["red_bricks"] as Array):
		(data()["red_bricks"] as Array).append(String(id))


func has_token(category: StringName, id: StringName) -> bool:
	return String(id) in (data()["red_bricks" if category == &"extras" else "tokens"] as Array)


## True when something is in the shop: it has a price, and its token was found.
func is_for_sale(category: StringName, id: StringName) -> bool:
	var item: Resource = BF.api.content.get_item(category, id)
	var rule: BFUnlockRule = item.get(&"unlock") if item != null else null
	if rule == null or is_unlocked(category, id):
		return false
	return rule.kind == BFUnlockRule.Kind.BUY or (rule.kind == BFUnlockRule.Kind.TOKEN and has_token(category, id))


func get_price(category: StringName, id: StringName) -> int:
	return (BF.api.content.get_item(category, id).get(&"unlock") as BFUnlockRule).price


## Tells players how they get something. The price is separate, see [method get_price].
func get_unlock_text(category: StringName, id: StringName) -> String:
	var rule: BFUnlockRule = BF.api.content.get_item(category, id).get(&"unlock")
	if rule == null:
		return ""
	var level: BFLevelDef = BF.api.content.get_item(&"levels", rule.level) as BFLevelDef
	var level_name: String = tr(level.display_name) if level != null else "?"
	match rule.kind:
		BFUnlockRule.Kind.BUY:
			return _get_buy_text(category)
		BFUnlockRule.Kind.TOKEN:
			return _get_buy_text(category) if has_token(category, id) else tr("Find the token, then buy it")
		BFUnlockRule.Kind.STORY:
			return tr("Finish %s") % level_name
		BFUnlockRule.Kind.MINIKIT:
			return tr("Find every minikit in %s") % level_name
		BFUnlockRule.Kind.GOLD_BRICKS:
			return tr("Collect %d gold bricks") % rule.amount
		BFUnlockRule.Kind.CUSTOM:
			return tr("Found during the adventure")
	return ""


func _get_buy_text(category: StringName) -> String:
	if category == &"characters":
		match BFEconomySettings.get_current().buy_characters:
			"character_screen":
				return tr("Buy it on the character screen")
			"both":
				return tr("Buy it in the shop or on the character screen")
			"nowhere":
				return tr("Found during the adventure")
	return tr("Buy it in the shop")


func buy(category: StringName, id: StringName) -> bool:
	if not is_for_sale(category, id) or get_studs() < get_price(category, id):
		return false
	add_studs(-get_price(category, id))
	unlock(category, id)
	BF.api.events.emit(&"item_bought", {&"category": category, &"id": id, &"price": get_price(category, id)})
	_save()
	return true


## Buys from cheap to expensive until the studs are gone. Returns the number of things.
func buy_all(category: StringName) -> int:
	var ids: Array[StringName] = []
	for id: StringName in list_ids(category):
		if is_for_sale(category, id):
			ids.append(id)
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return get_price(category, a) < get_price(category, b))
	var count: int = 0
	for id: StringName in ids:
		if not buy(category, id):
			break
		count += 1
	return count


func _save() -> void:
	if BF.api.save.current_slot >= 0:
		BF.api.save.save_game()


func has_map(level_id: StringName) -> bool:
	return String(level_id) in (data()["maps"] as Array)


func buy_map(level_id: StringName) -> bool:
	return _buy_simple("maps", level_id, BFEconomySettings.get_current().map_price)


func buy_hint(id: StringName) -> bool:
	for hint: BFHint in BFEconomySettings.get_current().hints:
		if hint.id == id:
			return _buy_simple("hints", id, hint.price)
	return false


func _buy_simple(list: String, id: StringName, price: int) -> bool:
	if String(id) in (data()[list] as Array) or get_studs() < price:
		return false
	add_studs(-price)
	(data()[list] as Array).append(String(id))
	_save()
	return true


## Returns the message to show, or an empty text when the code is wrong.
func use_code(text: String) -> String:
	for code: BFCheatCode in BFEconomySettings.get_current().codes:
		if code == null or code.code.strip_edges().to_upper() != text.strip_edges().to_upper() or code.code.is_empty():
			continue
		if code.code.to_upper() in (data()["codes"] as Array):
			return "You used this code already."
		(data()["codes"] as Array).append(code.code.to_upper())
		if code.unlocks != "nothing":
			unlock(StringName(code.unlocks), code.id)
		add_studs(code.studs)
		_save()
		return code.message
	return ""


# --- Unlocking and completion ------------------------------------------------------------------

func _is_rule_met(rule: BFUnlockRule) -> bool:
	match rule.kind:
		BFUnlockRule.Kind.STORY:
			return (data()["levels"] as Dictionary).has(String(rule.level)) and bool(get_level(rule.level)["story"])
		BFUnlockRule.Kind.MINIKIT:
			var def: BFLevelDef = BF.api.content.get_item(&"levels", rule.level) as BFLevelDef
			return def != null and def.minikit_total > 0 and get_found_count(rule.level, &"core.minikit") >= def.minikit_total
		BFUnlockRule.Kind.GOLD_BRICKS:
			return get_gold_bricks() >= rule.amount
	return false


## Unlocks everything whose rule is fulfilled now. Returns the names.
func check_unlocks() -> Array[String]:
	var names: Array[String] = []
	for category: StringName in [&"characters", &"vehicles", &"extras", &"levels", &"worlds"] as Array[StringName]:
		for id: StringName in list_ids(category):
			var item: Resource = BF.api.content.get_item(category, id)
			var rule: BFUnlockRule = item.get(&"unlock")
			if rule != null and _is_rule_met(rule) and unlock(category, id):
				names.append(str(item.get(&"display_name")))
	return names


## Everything that counts for 100%: [{"name", "done", "total", "weight"}, ...]
func get_completion_parts() -> Array[Dictionary]:
	var settings: BFEconomySettings = BFEconomySettings.get_current()
	var counts: Dictionary[String, Array] = {}
	var add: Callable = func(title: String, done: float, total: float, weight: float) -> void:
		if total > 0.0:
			var entry: Array = counts.get_or_add(title, [0.0, 0.0, weight])
			entry[0] += minf(done, total)
			entry[1] += total
	for id: StringName in get_story_levels():
		var def: BFLevelDef = BF.api.content.get_item(&"levels", id) as BFLevelDef
		var record: Dictionary = get_level(id)
		add.call("Story", float(bool(record["story"])), 1.0, settings.weight_story)
		if def.has_free_play:
			add.call("Free Play", float(bool(record["free_play"])), 1.0, settings.weight_free_play)
		if def.stud_target > 0:
			add.call(settings.stud_meter_name, float(bool(record["stud_meter"])), 1.0, settings.weight_stud_meter)
		add.call("Challenges", float((record["challenges"] as Array).size()), float(def.challenges.size()), settings.weight_challenge)
		for type_id: StringName in BF.api.content.get_ids(&"collectible_types"):
			var type: BFCollectibleType = BFCollectibleType.find(type_id)
			if type.scope != BFCollectibleType.Scope.LOOT:
				add.call(type.plural_name, float(get_found_count(id, type_id)), float(get_total(def, type_id)), type.completion_weight)
	for entry: Array in [[&"characters", "Characters", settings.weight_character], [&"vehicles", "Vehicles", settings.weight_vehicle], [&"extras", "Extras", settings.weight_extra]]:
		for id: StringName in list_ids(entry[0] as StringName):
			var rule: BFUnlockRule = BF.api.content.get_item(entry[0] as StringName, id).get(&"unlock")
			if String(id).begins_with("custom_") or rule == null or rule.kind == BFUnlockRule.Kind.CUSTOM or not _can_be_unlocked(entry[0] as StringName, id, rule):
				continue
			add.call(str(entry[1]), float(is_unlocked(entry[0] as StringName, id)), 1.0, float(entry[2]))
	for id: StringName in BF.api.content.get_ids(&"quests"):
		add.call("Quests", float(str((data()["quests"] as Dictionary).get(String(id), "")) == "done"), 1.0, settings.weight_quest)
	var result: Array[Dictionary] = []
	for title: String in counts:
		result.append({"name": title, "done": int(counts[title][0]), "total": int(counts[title][1]), "weight": counts[title][2]})
	return result


## Things whose token is nowhere in the game do not count for 100%.
func _can_be_unlocked(category: StringName, id: StringName, rule: BFUnlockRule) -> bool:
	if rule.kind != BFUnlockRule.Kind.TOKEN or is_unlocked(category, id) or has_token(category, id):
		return true
	return id in get_placed_rewards()


static var _rewards: Array[StringName] = []
static var _rewards_known: bool = false


## Rewards of all tokens and red bricks that are placed in levels.
static func get_placed_rewards() -> Array[StringName]:
	if _rewards_known and not Engine.is_editor_hint():
		return _rewards
	_rewards_known = true
	_rewards.clear()
	for level_id: StringName in BF.api.content.get_ids(&"levels"):
		var def: BFLevelDef = BF.api.content.get_item(&"levels", level_id) as BFLevelDef
		for index: int in def.sections.size():
			var section: BFLevelData = def.load_section(index) if ResourceLoader.exists(def.sections[index]) else null
			if section == null:
				continue
			for object: BFObjectData in section.objects:
				var reward: StringName = StringName(str(object.properties.get(&"reward", "")))
				if not reward.is_empty():
					_rewards.append(reward)
	return _rewards


static func forget_placed_rewards() -> void:
	_rewards_known = false


## 0 to 1.
func get_completion() -> float:
	var done: float = 0.0
	var total: float = 0.0
	for part: Dictionary in get_completion_parts():
		done += float(part["done"]) * float(part["weight"])
		total += float(part["total"]) * float(part["weight"])
	return done / total if total > 0.0 else 0.0


## 0 to 1 for one level.
func get_level_completion(id: StringName) -> float:
	var def: BFLevelDef = BF.api.content.get_item(&"levels", id) as BFLevelDef
	var record: Dictionary = get_level(id)
	var done: float = float(bool(record["story"])) + float(bool(record["stud_meter"]) and def.stud_target > 0) + (record["challenges"] as Array).size()
	var total: float = 1.0 + float(def.stud_target > 0) + def.challenges.size()
	for type_id: StringName in BF.api.content.get_ids(&"collectible_types"):
		var amount: int = get_total(def, type_id)
		if amount > 0 and BFCollectibleType.find(type_id).scope != BFCollectibleType.Scope.LOOT:
			done += minf(float(get_found_count(id, type_id)) / amount, 1.0)
			total += 1.0
	return done / total


## Loot is a collectible type that can be spent, such as wood or gems.
func get_loot(id: StringName) -> int:
	return int((data()["loot"] as Dictionary).get(String(id), 0))


func add_loot(id: StringName, amount: int) -> void:
	data()["loot"][String(id)] = maxi(get_loot(id) + amount, 0)


## Takes the loot when there is enough of everything.
func spend_loot(cost: Dictionary[StringName, int]) -> bool:
	for id: StringName in cost:
		if get_loot(id) < cost[id]:
			return false
	for id: StringName in cost:
		add_loot(id, -cost[id])
	return true
