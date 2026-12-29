@tool
class_name BFVehicleRail
extends BFLevelObject
## Pulls vehicles along a path. Players steer inside a window, for chases and space battles.

## Points relative to this object.
@export var path: PackedVector3Array = PackedVector3Array([Vector3.ZERO, Vector3(0.0, 0.0, -60.0)])
@export_range(1.0, 60.0, 0.5) var speed: float = 14.0
## Width and height of the area to steer in.
@export var area: Vector2 = Vector2(12.0, 6.0)
@export_range(1.0, 40.0, 0.5) var steer_speed: float = 9.0
## Vehicles that come this close are caught. 0 waits for the action "catch".
@export_range(0.0, 60.0, 0.5) var catch_radius: float = 6.0
## Starts again at the end.
@export var loops: bool = false
## Distance between vehicle and camera.
@export var camera_offset: Vector3 = Vector3(0.0, 3.0, 11.0)

## Vehicle -> [distance on the path, offset]
var riding: Dictionary[BFVehicle, Array] = {}
var curve: Curve3D = Curve3D.new()


func _ready() -> void:
	for index: int in path.size():
		var before: Vector3 = path[maxi(index - 1, 0)]
		var after: Vector3 = path[mini(index + 1, path.size() - 1)]
		var handle: Vector3 = (after - before) / 6.0
		curve.add_point(path[index], -handle, handle)


func _physics_process(_delta: float) -> void:
	if not is_enabled or catch_radius <= 0.0 or Engine.is_editor_hint():
		return
	for node: Node in get_tree().get_nodes_in_group(BFInteractable.GROUP):
		var vehicle: BFVehicle = node as BFVehicle
		if vehicle != null and vehicle.driver != null and vehicle.rail == null and vehicle.body.global_position.distance_to(global_transform * curve.get_point_position(0)) < catch_radius:
			catch(vehicle)


func catch(vehicle: BFVehicle) -> void:
	if riding.has(vehicle):
		return
	var side: float = clampf(riding.size() * 4.0, 0.0, area.x * 0.5)
	riding[vehicle] = [curve.get_closest_offset(global_transform.affine_inverse() * vehicle.body.global_position), Vector2(side, 0.0)]
	vehicle.rail = self
	vehicle._update_camera()
	if vehicle.driver != null and vehicle.driver.get_player() != null:
		var camera: BFCameraRail3D = BFCameraRail3D.new()
		camera.rail = self
		BF.api.camera.push_mode(self, camera)
	send(&"caught")


func release(vehicle: BFVehicle) -> void:
	riding.erase(vehicle)
	if is_instance_valid(vehicle):
		vehicle.rail = null
		vehicle.speed = speed
		vehicle.heading.y = 0.0
		vehicle.heading = vehicle.heading.normalized()
	if riding.is_empty():
		BF.api.camera.pop_mode(self)
	if is_instance_valid(vehicle):
		vehicle._update_camera()


## Frame of the path at a distance: -Z of the basis points forward.
func sample(distance: float) -> Transform3D:
	var place: Vector3 = global_transform * curve.sample_baked(distance, true)
	var ahead: Vector3 = global_transform * curve.sample_baked(minf(distance + 0.5, curve.get_baked_length()), true)
	var behind: Vector3 = global_transform * curve.sample_baked(maxf(distance - 0.5, 0.0), true)
	return BFCameraMode.look(place, place + (ahead - behind)) if not ahead.is_equal_approx(behind) else Transform3D(Basis.IDENTITY, place)


func move(vehicle: BFVehicle, intent: BFIntent, delta: float) -> void:
	var state: Array = riding[vehicle]
	var offset: Vector2 = state[1]
	var pace: float = speed * (vehicle.def.boost_factor if vehicle.boost_left > 0.0 else 1.0)
	var distance: float = float(state[0]) + pace * delta
	if distance >= curve.get_baked_length():
		if loops:
			distance = fmod(distance, curve.get_baked_length())
		else:
			send(&"finished", {&"character": vehicle.driver})
			release(vehicle)
			return
	var wish: Vector2 = intent.stick.limit_length() * steer_speed
	offset += wish * delta
	offset = offset.clamp(-area * 0.5, area * 0.5)
	state[0] = distance
	state[1] = offset
	var frame: Transform3D = sample(distance)
	var goal: Vector3 = frame * Vector3(offset.x, offset.y, 0.0)
	vehicle.speed = pace
	vehicle.turning = clampf(-wish.x / steer_speed, -1.0, 1.0)
	vehicle.climbing = clampf(wish.y / steer_speed, -1.0, 1.0)
	vehicle.heading = -frame.basis.z
	vehicle.body.velocity = (goal - vehicle.body.global_position) / maxf(delta, 0.001)
	if vehicle.body.velocity.length() > pace * 4.0:
		vehicle.body.velocity = vehicle.body.velocity.limit_length(pace * 4.0)
	vehicle.body.move_and_slide()


## Where a destroyed vehicle comes back.
func get_return_place(vehicle: BFVehicle) -> Transform3D:
	var state: Array = riding.get(vehicle, [0.0, Vector2.ZERO])
	state[1] = Vector2.ZERO
	var frame: Transform3D = sample(state[0] as float)
	return Transform3D(frame.basis * Basis(Vector3.UP, PI), frame.origin)


func get_leader() -> BFVehicle:
	for vehicle: BFVehicle in riding.keys():
		if not is_instance_valid(vehicle):
			riding.erase(vehicle)
		elif vehicle.driver != null and vehicle.driver.get_player() != null:
			return vehicle
	return null


func _exit_tree() -> void:
	if not Engine.is_editor_hint() and BF.api != null:
		BF.api.camera.pop_mode(self)


func get_logic_events() -> Array[StringName]:
	return [&"caught", &"finished"]


func get_logic_actions() -> Array[StringName]:
	var actions: Array[StringName] = super()
	actions.append_array([&"catch", &"release"])
	return actions


func run_action(action: StringName, argument: Variant = null) -> void:
	match action:
		&"catch":
			for node: Node in get_tree().get_nodes_in_group(BFInteractable.GROUP):
				if node is BFVehicle and (node as BFVehicle).driver != null:
					catch(node as BFVehicle)
		&"release":
			for vehicle: BFVehicle in riding.keys():
				release(vehicle)
		_:
			super(action, argument)


func describe_for_solver(info: BFSolveInfo) -> void:
	info.required = BFTagRequirement.new()
	info.reach = maxf(catch_radius, 2.0)
	info.reach_up = 60.0
	info.reach_down = 60.0
	info.events = [&"caught", &"finished"]
	# Many short pieces, because players can pick things up anywhere along the curve.
	var pieces: int = maxi(ceili(curve.get_baked_length() / 5.0), 1)
	for index: int in pieces:
		var from: float = curve.get_baked_length() * index / pieces
		info.add_way(global_transform * curve.sample_baked(from, true), global_transform * curve.sample_baked(from + curve.get_baked_length() / pieces, true))
