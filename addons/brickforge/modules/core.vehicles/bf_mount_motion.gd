@tool
class_name BFMountMotion
extends BFWalkerMotion
## Animals. They swim slowly instead of sinking.


func move(vehicle: BFVehicle, intent: BFIntent, delta: float) -> void:
	super(vehicle, intent, delta)
	var depth: float = vehicle.get_water_depth()
	if depth > 0.7:
		vehicle.body.velocity.y = clampf((depth - 0.7) * 6.0, 0.0, 4.0)
		vehicle.speed = minf(vehicle.speed, vehicle.def.max_speed * 0.4)
		if intent.is_pressed(&"jump"):
			vehicle.body.velocity.y = 8.0
