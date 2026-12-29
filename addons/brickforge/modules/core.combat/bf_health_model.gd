@tool
class_name BFHealthModel
extends RefCounted
## How health is counted. This class is the service interface and the classic implementation: one unit is half a heart.
## [member BFCharacter.health] is always a whole number of these units.


static func get_default() -> BFHealthModel:
	return BF.service(&"health_model") as BFHealthModel


## The model the game settings ask for.
static func make_for(config: BFGameConfig) -> BFHealthModel:
	return BFNumberHealthModel.new(config.points_per_half_heart) if config.health_style == "numbers" else BFHealthModel.new()


## Follows changed game settings in the editor. A model from a module stays.
static func apply_settings(config: BFGameConfig) -> void:
	if get_default().get_script() in [BFHealthModel, BFNumberHealthModel]:
		BF.api.services.replace(&"health_model", make_for(config))


## False shows a bar with numbers instead of hearts.
func uses_hearts() -> bool:
	return true


## Units for an amount in half hearts. Damage, healing and maximums of ordinary content are written in half hearts.
func from_half_hearts(half_hearts: int) -> int:
	return half_hearts


func get_max_health(character: BFCharacter) -> int:
	return from_half_hearts(character.def.max_hearts * 2)


func get_boss_health(boss: BFBossDefinition) -> int:
	return from_half_hearts(boss.health)


func get_vehicle_health(vehicle: BFVehicleDef) -> int:
	return from_half_hearts(vehicle.max_hearts * 2)


## Units a hit takes from a character, after weaknesses and difficulty.
func get_damage(character: BFCharacter, hit: BFHit) -> int:
	return (BF.service(&"combat") as BFCombatSystem).get_damage(character, hit)


func get_vehicle_damage(_vehicle: BFVehicle, hit: BFHit) -> int:
	return from_half_hearts(hit.amount)


## Text for the HUD, such as "150 / 200".
func get_text(health: int, maximum: int) -> String:
	return "%d / %d" % [health, maximum]
