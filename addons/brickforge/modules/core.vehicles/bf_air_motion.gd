@tool
class_name BFAirMotion
extends BFVehicleMotion
## Planes and flying ships. Jump climbs, special goes down. Close to the ground, special gets out.

## How quickly the height changes, compared to the top speed.
var climb_factor: float = 0.45
var falls_without_driver: bool = true


func move(vehicle: BFVehicle, intent: BFIntent, delta: float) -> void:
	steer(vehicle, intent.move, delta, 0.7)
	apply_grip(vehicle, delta)
	var body: CharacterBody3D = vehicle.body
	var climb: float = 0.0
	if vehicle.driver == null:
		climb = -5.0 if falls_without_driver else 0.0
	elif intent.is_held(&"jump"):
		climb = vehicle.def.max_speed * climb_factor
	elif intent.is_held(&"special"):
		climb = -vehicle.def.max_speed * climb_factor
	if body.global_position.y > vehicle.home.origin.y + vehicle.def.ceiling:
		climb = minf(climb, 0.0)
	body.velocity.y = move_toward(body.velocity.y, climb, vehicle.def.acceleration * 1.5 * delta)
	vehicle.climbing = body.velocity.y / maxf(vehicle.def.max_speed * climb_factor, 1.0)
	body.move_and_slide()
	if body.is_on_wall():
		vehicle.speed = minf(vehicle.speed, body.get_real_velocity().length() + 2.0)
