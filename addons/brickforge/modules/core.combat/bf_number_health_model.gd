@tool
class_name BFNumberHealthModel
extends BFHealthModel
## Health as points. Hearts and half hearts of ordinary content are converted, and content can name exact points.

var points_per_half_heart: int = 25


func _init(points: int = 25) -> void:
	points_per_half_heart = maxi(points, 1)


func uses_hearts() -> bool:
	return false


func from_half_hearts(half_hearts: int) -> int:
	return half_hearts * points_per_half_heart


func get_max_health(character: BFCharacter) -> int:
	return character.def.health_points if character.def.health_points > 0 else super(character)


func get_boss_health(boss: BFBossDefinition) -> int:
	return boss.health_points if boss.health_points > 0 else super(boss)


func get_vehicle_health(vehicle: BFVehicleDef) -> int:
	return vehicle.health_points if vehicle.health_points > 0 else super(vehicle)


## The combat rules calculate with points here, so half damage of one point-heavy hit is not rounded to half hearts.
func get_damage(character: BFCharacter, hit: BFHit) -> int:
	return super(character, hit.in_points(points_per_half_heart))


func get_vehicle_damage(_vehicle: BFVehicle, hit: BFHit) -> int:
	return hit.get_points(points_per_half_heart)
