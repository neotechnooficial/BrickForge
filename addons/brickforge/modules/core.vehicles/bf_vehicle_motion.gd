@tool
class_name BFVehicleMotion
extends RefCounted
## Base class of vehicle types. Register new ones in the "vehicle_types" category.
## Change [member BFVehicle.heading], [member BFVehicle.speed] and the velocity of [member BFVehicle.body].

const GRAVITY: float = 26.0


## Called every physics frame. Without a driver [param intent] is empty.
func move(_vehicle: BFVehicle, _intent: BFIntent, _delta: float) -> void:
	pass


## True when riders may get out here.
func can_land(vehicle: BFVehicle) -> bool:
	return vehicle.body.is_on_floor() or vehicle.get_height_above_ground(2.0) < 1.6


## Turns towards the wished direction and changes the speed. Returns the speed that was asked for.
static func steer(vehicle: BFVehicle, wish: Vector3, delta: float, turn_when_standing: float = 0.35) -> float:
	var def: BFVehicleDef = vehicle.def
	var flat: Vector3 = Vector3(wish.x, 0.0, wish.z)
	var strength: float = minf(flat.length(), 1.0)
	var target: float = 0.0
	var top: float = def.max_speed * (def.boost_factor if vehicle.boost_left > 0.0 else 1.0)
	if strength > 0.1:
		var direction: Vector3 = flat.normalized()
		var alignment: float = vehicle.heading.dot(direction)
		if def.chase_camera and alignment < -0.6 and turn_when_standing < 1.0:
			# Pulling back brakes first and then drives backwards.
			target = -top * 0.4 * strength
		else:
			var factor: float = lerpf(turn_when_standing, 1.0, clampf(absf(vehicle.speed) / (def.max_speed * 0.4), 0.0, 1.0))
			var angle: float = vehicle.heading.signed_angle_to(direction, Vector3.UP)
			var step: float = clampf(angle, -deg_to_rad(def.turn_speed) * factor * delta, deg_to_rad(def.turn_speed) * factor * delta)
			vehicle.heading = vehicle.heading.rotated(Vector3.UP, step).normalized()
			vehicle.turning = clampf(angle * 2.0, -1.0, 1.0) * factor
			target = top * strength * clampf(alignment + 0.3, 0.3, 1.0)
	elif vehicle.boost_left > 0.0:
		target = top
	var rate: float = def.acceleration * (1.0 if target != 0.0 else 0.7) * (2.0 if vehicle.boost_left > 0.0 else 1.0)
	vehicle.speed = move_toward(vehicle.speed, target, rate * delta)
	return target


## Moves the flat velocity towards the heading. Low grip slides.
static func apply_grip(vehicle: BFVehicle, delta: float) -> void:
	var flat: Vector3 = Vector3(vehicle.body.velocity.x, 0.0, vehicle.body.velocity.z)
	flat = flat.lerp(vehicle.heading * vehicle.speed, 1.0 - pow(1.0 - vehicle.def.grip * 0.98, delta * 20.0))
	vehicle.body.velocity.x = flat.x
	vehicle.body.velocity.z = flat.z
