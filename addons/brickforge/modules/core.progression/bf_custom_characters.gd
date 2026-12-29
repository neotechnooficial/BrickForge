@tool
class_name BFCustomCharacters
extends RefCounted
## Characters that players mix from the parts of unlocked ones. Service "custom_characters".
## Every slot stores only ids, so a save file can never bring in other content.

const SLOTS: int = 4
## Part -> name in the menu.
const PARTS: Dictionary[StringName, String] = {
	&"hat": "Hair and hat", &"face": "Face", &"body": "Outfit", &"legs": "Legs", &"hands": "Items and powers", &"cape": "Back",
}
const FIRST_NAMES: PackedStringArray = ["Captain", "Doctor", "Sir", "Lady", "Agent", "Professor", "Little", "Mighty", "Baron", "Chef"]
const LAST_NAMES: PackedStringArray = ["Brickley", "Studson", "Clutchwell", "Plates", "Slope", "Hinge", "Rattle", "Snap", "Wobble", "Cobble"]


static func get_default() -> BFCustomCharacters:
	return BF.service(&"custom_characters") as BFCustomCharacters


func _get_all() -> Dictionary:
	return (BF.service(&"progress") as BFProgress).data()["custom_characters"]


static func get_id(slot: int) -> StringName:
	return StringName("custom_%d" % (slot + 1))


## {"name": String, part: character id}. Empty when the slot is free.
func get_recipe(slot: int) -> Dictionary:
	# Save files can be edited by hand.
	var stored: Variant = _get_all().get(str(slot))
	return stored if stored is Dictionary else {}


func get_donors() -> Array[StringName]:
	var result: Array[StringName] = []
	for id: StringName in (BF.service(&"progress") as BFProgress).get_unlocked_characters():
		var def: BFCharacterDef = BF.api.content.get_item(&"characters", id) as BFCharacterDef
		if not String(id).begins_with("custom_") and def.body_type == &"core.minifig":
			result.append(id)
	return result


func start_recipe(slot: int) -> Dictionary:
	var recipe: Dictionary = get_recipe(slot).duplicate()
	if recipe.is_empty():
		var donors: Array[StringName] = get_donors()
		recipe["name"] = make_name()
		for part: StringName in PARTS:
			recipe[String(part)] = String(donors[randi() % donors.size()]) if not donors.is_empty() else ""
	return recipe


static func make_name() -> String:
	return "%s %s" % [FIRST_NAMES[randi() % FIRST_NAMES.size()], LAST_NAMES[randi() % LAST_NAMES.size()]]


func store(slot: int, recipe: Dictionary) -> void:
	if slot < 0 or slot >= SLOTS:
		return
	_get_all()[str(slot)] = recipe.duplicate()
	refresh()


## Adds the characters of the current save to the game.
func refresh() -> void:
	for slot: int in SLOTS:
		BF.api.content.remove(&"characters", get_id(slot))
		var recipe: Dictionary = get_recipe(slot)
		if not recipe.is_empty():
			BF.api.content.add(&"characters", make_def(recipe, get_id(slot)))
			BFPortraits.forget("c:%s:" % get_id(slot))


static func _get_donor(recipe: Dictionary, part: StringName) -> BFCharacterDef:
	var def: BFCharacterDef = BF.api.content.get_item(&"characters", StringName(str(recipe.get(String(part), "")))) as BFCharacterDef
	return def if def != null else BFCharacterDef.new()


static func _copy_paint(to: BFFigureAppearance, from: BFFigureAppearance, parts: PackedStringArray) -> void:
	for key: String in from.paint:
		if key.get_slice("/", 0) in parts:
			to.paint[key] = from.paint[key]


## Tags come from the outfit, powers and way of fighting from the items.
static func make_def(recipe: Dictionary, id: StringName) -> BFCharacterDef:
	var def: BFCharacterDef = BFCharacterDef.new()
	def.id = id
	def.display_name = str(recipe.get("name", "Hero")).left(24)
	def.group = "My Characters"
	def.unlock = BFUnlockRule.new()
	var look: BFFigureAppearance = BFFigureAppearance.new()
	var hat: BFFigureAppearance = _get_donor(recipe, &"hat").appearance
	look.headgear = hat.headgear
	look.headgear_color = hat.headgear_color
	look.hair = hat.hair
	var face: BFFigureAppearance = _get_donor(recipe, &"face").appearance
	for property: StringName in [&"face", &"face_art", &"skin", &"angry_face", &"scared_face", &"happy_face"] as Array[StringName]:
		look.set(property, face.get(property))
	var body_owner: BFCharacterDef = _get_donor(recipe, &"body")
	for property: StringName in [&"torso", &"arms", &"hands", &"accent", &"torso_pattern", &"torso_print", &"torso_back_print", &"torso_art", &"torso_back_art", &"neck"] as Array[StringName]:
		look.set(property, body_owner.appearance.get(property))
	var legs: BFFigureAppearance = _get_donor(recipe, &"legs").appearance
	for property: StringName in [&"legs", &"hips", &"legs_print", &"legs_art"] as Array[StringName]:
		look.set(property, legs.get(property))
	_copy_paint(look, hat, ["hair"])
	_copy_paint(look, face, ["head"])
	_copy_paint(look, body_owner.appearance, ["torso", "right_arm", "left_arm", "right_forearm", "left_forearm", "right_hand", "left_hand"])
	_copy_paint(look, legs, ["hips", "right_leg", "left_leg"])
	var hands_owner: BFCharacterDef = _get_donor(recipe, &"hands")
	look.right_hand = hands_owner.appearance.right_hand
	look.left_hand = hands_owner.appearance.left_hand
	look.item_color = hands_owner.appearance.item_color
	var cape: BFFigureAppearance = _get_donor(recipe, &"cape").appearance
	for property: StringName in [&"cape", &"back", &"wings", &"tail", &"extra_color"] as Array[StringName]:
		look.set(property, cape.get(property))
	def.appearance = look
	def.tags = body_owner.tags.duplicate()
	def.voice_sound = _get_donor(recipe, &"face").voice_sound
	def.animation_style = _get_donor(recipe, &"legs").animation_style
	def.abilities = hands_owner.abilities.duplicate()
	def.melee_style = hands_owner.melee_style
	def.melee_damage = hands_owner.melee_damage
	def.melee_reach = hands_owner.melee_reach
	def.can_block = hands_owner.can_block
	def.can_deflect = hands_owner.can_deflect
	return def
