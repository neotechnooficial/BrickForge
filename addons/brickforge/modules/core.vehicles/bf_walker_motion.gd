@tool
class_name BFWalkerMotion
extends BFGroundMotion
## Machines on legs. They turn on the spot. Groups named "leg" swing.


func move(vehicle: BFVehicle, intent: BFIntent, delta: float) -> void:
	steer(vehicle, intent.move, delta, 1.0)
	vehicle.body.velocity.x = vehicle.heading.x * vehicle.speed
	vehicle.body.velocity.z = vehicle.heading.z * vehicle.speed
	vehicle.body.velocity.y -= GRAVITY * delta
	if vehicle.def.jump_height > 0.0 and intent.is_pressed(&"jump") and vehicle.body.is_on_floor():
		vehicle.body.velocity.y = sqrt(2.0 * GRAVITY * vehicle.def.jump_height)
	vehicle.body.move_and_slide()
	if vehicle.body.is_on_wall():
		vehicle.speed = minf(vehicle.speed, vehicle.body.get_real_velocity().length() + 1.0)
