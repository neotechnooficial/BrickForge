@tool
class_name BFEconomySettings
extends Resource
## Names, values, prices and weights of everything that can be collected. Made on the page "Collectibles & Economy".

@export_group("Studs")
@export var stud_kinds: Array[BFStudKind] = []
@export_range(0.5, 6.0, 0.1) var magnet_radius: float = 1.6
## Name of the reward for enough studs in a level.
@export var stud_meter_name: String = "Brick Hero"
## Studs show the way to the objective after this many seconds without progress. 0 never.
@export_range(0.0, 300.0, 5.0) var guide_after_seconds: float = 40.0

@export_group("Gold Bricks")
@export var gold_for_each_challenge: int = 1
@export var gold_for_super_story: int = 5

@export_group("Shop")
## Where players buy characters. The character screen opens in Free Play.
@export_enum("shop", "character_screen", "both", "nowhere") var buy_characters: String = "shop"
@export var sells_vehicles: bool = true
@export var sells_extras: bool = true
@export var has_buy_all: bool = true
@export var hints: Array[BFHint] = []
## Price of a map that shows all collectibles of one level. 0 sells none.
@export var map_price: int = 25000

@export_group("Codes")
@export var codes: Array[BFCheatCode] = []

@export_group("Completion")
## Parts of 100%. Collectible types have their own weight.
@export_range(0.0, 20.0, 0.5) var weight_story: float = 4.0
@export_range(0.0, 20.0, 0.5) var weight_free_play: float = 1.0
@export_range(0.0, 20.0, 0.5) var weight_stud_meter: float = 1.0
@export_range(0.0, 20.0, 0.5) var weight_challenge: float = 0.5
@export_range(0.0, 20.0, 0.5) var weight_character: float = 0.5
@export_range(0.0, 20.0, 0.5) var weight_vehicle: float = 0.5
@export_range(0.0, 20.0, 0.5) var weight_extra: float = 0.5
@export_range(0.0, 20.0, 0.5) var weight_quest: float = 1.0


## Files made before 1.6 had a switch for the shop.
func _set(property: StringName, value: Variant) -> bool:
	if property != &"sells_characters":
		return false
	buy_characters = "shop" if value else "nowhere"
	return true


func sells_in_shop() -> bool:
	return buy_characters in ["shop", "both"]


func sells_on_character_screen() -> bool:
	return buy_characters in ["character_screen", "both"]


static func make_default() -> BFEconomySettings:
	var result: BFEconomySettings = BFEconomySettings.new()
	result.stud_kinds = [
		BFStudKind.make(&"purple", 10000, Color("9b3fd4")), BFStudKind.make(&"blue", 1000, Color("2a7de1")),
		BFStudKind.make(&"gold", 100, Color("f2b705")), BFStudKind.make(&"silver", 10, Color("b9c0ca")),
	]
	return result


## Settings of the project, or the defaults.
static func get_current() -> BFEconomySettings:
	var chosen: BFEconomySettings = BF.api.config.module_settings.get(&"core.collectibles") as BFEconomySettings
	if chosen != null:
		return chosen
	if _defaults == null:
		_defaults = make_default()
	return _defaults


static var _defaults: BFEconomySettings
