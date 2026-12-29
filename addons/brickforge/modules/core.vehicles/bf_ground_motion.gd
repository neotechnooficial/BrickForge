@tool
class_name BFGroundMotion
extends BFVehicleMotion
## Cars and bikes.


func move(vehicle: BFVehicle, intent: BFIntent, delta: float) -> void:
	steer(vehicle, intent.move, delta, 0.35)
	apply_grip(vehicle, delta)
	var body: CharacterBody3D = vehicle.body
	body.velocity.y -= GRAVITY * delta
	if vehicle.def.jump_height > 0.0 and intent.is_pressed(&"jump") and body.is_on_floor():
		body.velocity.y = sqrt(2.0 * GRAVITY * vehicle.def.jump_height)
		BFAudio.get_default().play_at(&"jump", body.global_position, 0.7)
	body.move_and_slide()
	if body.is_on_wall():
		# Hitting a wall costs speed, sliding along it does not.
		var along: float = 1.0 - clampf(-body.get_wall_normal().dot(vehicle.heading) * signf(vehicle.speed), 0.0, 1.0)
		vehicle.speed *= lerpf(0.8, 1.0, along)
	if vehicle.get_water_depth() > 1.2:
		vehicle.wreck()
