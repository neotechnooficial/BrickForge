@tool
class_name BFWaterMotion
extends BFVehicleMotion
## Boats. They float on water areas and are very slow on land.


func move(vehicle: BFVehicle, intent: BFIntent, delta: float) -> void:
	steer(vehicle, intent.move, delta, 0.3)
	var body: CharacterBody3D = vehicle.body
	var depth: float = vehicle.get_water_depth()
	if depth > -0.25:
		var bob: float = sin(vehicle.clock * 1.8) * 0.05
		body.velocity.y = clampf((depth - 0.2 + bob) * 5.0, -4.0, 4.0)
	else:
		body.velocity.y -= GRAVITY * delta
		if body.is_on_floor():
			vehicle.speed = clampf(vehicle.speed, -1.0, 1.0)
	apply_grip(vehicle, delta)
	body.move_and_slide()
	if body.is_on_wall():
		vehicle.speed *= 0.9


func can_land(_vehicle: BFVehicle) -> bool:
	return true
