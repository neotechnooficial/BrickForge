@tool
class_name BFProgressMenus
extends RefCounted
## Lists and actions of the shop, extras, codes, collection and character workshop screens.

const CATEGORIES: Dictionary[String, String] = {"characters": "Characters", "vehicles": "Vehicles", "extras": "Extras", "hints": "Hints", "maps": "Maps"}
const CODE_LENGTH: int = 12
const LOCKED: Color = Color(0.62, 0.64, 0.7)
const DONE: Color = Color("7fe08a")

static var _category: String = "characters"
static var _code: String = ""
static var _code_message: String = ""
static var _slot: int = -1
static var _recipe: Dictionary = {}
static var _preview: BFCharacterDef


static func register(menus: BFMenus, api: BFApi) -> void:
	api.hud.register_source(&"shop", _read_shop)
	api.hud.register_source(&"extras", func(_index: int) -> Variant: return {"list": list_extras()})
	api.hud.register_source(&"codes", func(_index: int) -> Variant: return {"text": _code.rpad(1, "_"), "message": _code_message})
	api.hud.register_source(&"collection", _read_collection)
	api.hud.register_source(&"workshop", _read_workshop)
	menus.register_action("shop_category", func(argument: String) -> void: _category = argument)
	menus.register_action("buy", _buy)
	menus.register_action("buy_all", func(_argument: String) -> void:
		if _progress().buy_all(StringName(_category)) == 0:
			BFAudio.get_default().play(&"denied"))
	menus.register_action("extra", func(argument: String) -> void: BFExtras.get_default().toggle(StringName(argument)))
	menus.register_action("code_key", func(argument: String) -> void:
		_code_message = ""
		_code = (_code + argument).left(CODE_LENGTH))
	menus.register_action("code_delete", func(_argument: String) -> void: _code = _code.left(-1))
	menus.register_action("code_enter", _enter_code)
	menus.register_action("super_story", func(_argument: String) -> void:
		if BFSuperStory.is_available():
			menus.close_all()
			BFSuperStory.get_default().start())
	menus.register_action("workshop_slot", _open_slot)
	menus.register_action("workshop_next", _next_part)
	menus.register_action("workshop_name", func(_argument: String) -> void:
		_recipe["name"] = BFCustomCharacters.make_name()
		_update_preview())
	menus.register_action("workshop_save", func(_argument: String) -> void:
		BFCustomCharacters.get_default().store(_slot, _recipe)
		if BF.api.save.current_slot >= 0:
			BF.api.save.save_game()
		menus.back())


static func _progress() -> BFProgress:
	return BF.service(&"progress") as BFProgress


static func _number(value: int) -> String:
	return BFBinding.group_digits(value)


# --- Shop --------------------------------------------------------------------------------------

static func _is_category_open(category: String) -> bool:
	var settings: BFEconomySettings = BFEconomySettings.get_current()
	match category:
		"characters":
			return settings.sells_in_shop()
		"vehicles":
			return settings.sells_vehicles
		"extras":
			return settings.sells_extras
		"hints":
			return not settings.hints.is_empty()
	return settings.map_price > 0


static func _read_shop(_index: int) -> Variant:
	var tabs: Array[Dictionary] = []
	if not _is_category_open(_category):
		var open: Array = CATEGORIES.keys().filter(_is_category_open)
		_category = str(open[0]) if not open.is_empty() else _category
	for category: String in CATEGORIES:
		if _is_category_open(category):
			tabs.append({"text": CATEGORIES[category], "action": "shop_category:" + category, "color": Color("ffd23c") if category == _category else Color.WHITE})
	return {
		"tabs": tabs, "items": list_shop(_category) if _is_category_open(_category) else [], "category": CATEGORIES.get(_category, ""),
		"can_buy_all": BFEconomySettings.get_current().has_buy_all and _category in ["characters", "vehicles", "extras"],
	}


## Things on sale first, then things whose token is still missing.
static func list_shop(category: String) -> Array[Dictionary]:
	var progress: BFProgress = _progress()
	var settings: BFEconomySettings = BFEconomySettings.get_current()
	var result: Array[Dictionary] = []
	if category == "hints":
		for hint: BFHint in settings.hints:
			var is_known: bool = String(hint.id) in (progress.data()["hints"] as Array)
			result.append({
				"text": hint.title, "detail": hint.text if is_known else _number(hint.price), "action": "" if is_known else "buy:hints:%s" % hint.id,
				"info": hint.text if is_known else "", "disabled": not is_known and progress.get_studs() < hint.price,
			})
		return result
	if category == "maps":
		for id: StringName in BFProgress.get_story_levels():
			if not progress.is_unlocked(&"levels", id):
				continue
			var has_map: bool = progress.has_map(id)
			result.append({
				"text": (BF.api.content.get_item(&"levels", id) as BFLevelDef).display_name, "detail": "Bought" if has_map else _number(settings.map_price),
				"action": "buy:maps:%s" % id, "disabled": has_map or progress.get_studs() < settings.map_price,
			})
		return result
	var hidden: Array[Dictionary] = []
	for id: StringName in BFProgress.list_ids(StringName(category)):
		var item: Resource = BF.api.content.get_item(StringName(category), id)
		var rule: BFUnlockRule = item.get(&"unlock")
		if rule == null or progress.is_unlocked(StringName(category), id):
			continue
		if progress.is_for_sale(StringName(category), id):
			var price: int = progress.get_price(StringName(category), id)
			var entry: Dictionary = {
				"text": str(item.get(&"display_name")), "detail": _number(price), "action": "buy:%s:%s" % [category, id],
				"disabled": progress.get_studs() < price, "info": str(item.get(&"description")) if item.get(&"description") != null else "", "price": price,
			}
			if item is BFCharacterDef:
				entry["icon"] = BFPortraits.get_character(item as BFCharacterDef)
			result.append(entry)
		elif rule.kind == BFUnlockRule.Kind.TOKEN:
			hidden.append({"text": "???", "detail": "", "disabled": true, "color": LOCKED})
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["price"] < b["price"])
	result.append_array(hidden)
	return result


static func _buy(argument: String) -> void:
	var parts: PackedStringArray = argument.split(":", true, 1)
	if parts.size() < 2:
		return
	var id: StringName = StringName(parts[1])
	var is_done: bool = false
	match parts[0]:
		"hints":
			is_done = _progress().buy_hint(id)
		"maps":
			is_done = _progress().buy_map(id)
		"characters", "vehicles", "extras":
			is_done = _progress().buy(StringName(parts[0]), id)
	BFAudio.get_default().play(&"collect" if is_done else &"denied")


# --- Extras and codes --------------------------------------------------------------------------

static func list_extras() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for id: StringName in BF.api.content.get_ids(&"extras"):
		var extra: BFExtra = BF.api.content.get_item(&"extras", id) as BFExtra
		if not _progress().is_unlocked(&"extras", id):
			result.append({"text": "???", "disabled": true, "color": LOCKED})
			continue
		var is_on: bool = BFExtras.get_default().is_active(id)
		result.append({
			"text": extra.display_name, "detail": "On" if is_on else "Off", "action": "extra:%s" % id, "info": extra.description,
			"icon": extra.icon, "color": DONE if is_on else Color.WHITE,
		})
	return result


static func _enter_code(_argument: String) -> void:
	var message: String = _progress().use_code(_code)
	_code_message = message if not message.is_empty() else "That code does nothing."
	BFAudio.get_default().play(&"collect" if not message.is_empty() else &"denied")
	_code = ""


# --- Collection --------------------------------------------------------------------------------

static func _read_collection(_index: int) -> Variant:
	var parts: Array[Dictionary] = []
	for part: Dictionary in _progress().get_completion_parts():
		var is_done: bool = int(part["done"]) >= int(part["total"])
		parts.append({"text": part["name"], "detail": "%d / %d" % [part["done"], part["total"]], "color": DONE if is_done else Color.WHITE})
	var levels: Array[Dictionary] = []
	for id: StringName in BFProgress.get_story_levels():
		var title: String = (BF.api.content.get_item(&"levels", id) as BFLevelDef).display_name
		levels.append({"text": title, "detail": BFBinding.format(_progress().get_level_completion(id), "percent")})
	return {"parts": parts, "levels": levels, "percent": _progress().get_completion()}


# --- Character workshop ------------------------------------------------------------------------

static func _read_workshop(_index: int) -> Variant:
	var custom: BFCustomCharacters = BFCustomCharacters.get_default()
	var slots: Array[Dictionary] = []
	for slot: int in BFCustomCharacters.SLOTS:
		var recipe: Dictionary = custom.get_recipe(slot)
		var entry: Dictionary = {"text": str(recipe.get("name", "Empty")), "action": "workshop_slot:%d" % slot}
		if not recipe.is_empty():
			entry["icon"] = BFPortraits.get_character(BF.api.content.get_item(&"characters", BFCustomCharacters.get_id(slot)) as BFCharacterDef)
		slots.append(entry)
	var parts: Array[Dictionary] = []
	for part: StringName in BFCustomCharacters.PARTS:
		var donor: BFCharacterDef = BF.api.content.get_item(&"characters", StringName(str(_recipe.get(String(part), "")))) as BFCharacterDef
		parts.append({"text": BFCustomCharacters.PARTS[part], "detail": donor.display_name if donor != null else "-", "action": "workshop_next:%s" % part})
	return {
		"slots": slots, "parts": parts, "name": str(_recipe.get("name", "")),
		"picture": BFPortraits.get_character(_preview) if _preview != null else null,
	}


static func _open_slot(argument: String) -> void:
	_slot = clampi(argument.to_int(), 0, BFCustomCharacters.SLOTS - 1)
	_recipe = BFCustomCharacters.get_default().start_recipe(_slot)
	_update_preview()
	BFMenus.get_default().open(&"workshop_edit")


static func _next_part(argument: String) -> void:
	var donors: Array[StringName] = BFCustomCharacters.get_default().get_donors()
	if donors.is_empty():
		return
	_recipe[argument] = String(donors[(donors.find(StringName(str(_recipe.get(argument, "")))) + 1) % donors.size()])
	_update_preview()


static func _update_preview() -> void:
	BFPortraits.forget("c:workshop_preview:")
	_preview = BFCustomCharacters.make_def(_recipe, &"workshop_preview")
