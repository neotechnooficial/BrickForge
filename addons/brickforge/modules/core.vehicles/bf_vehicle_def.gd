@tool
class_name BFVehicleDef
extends Resource
## Everything that makes up a vehicle. Made in the Vehicle Editor.

@export var id: StringName
@export var display_name: String = "New Vehicle"
## Group in menus, such as "Cars".
@export var group: String = "Cars"
## A registered vehicle type: core.ground, core.walker, core.air, core.space, core.water or core.mount.
@export var type: StringName = &"core.ground"
## Brick model. Groups named wheel, propeller or leg move by themselves. Sockets: seat, seat_2, muzzle, exhaust.
@export var model: BFPropData = BFPropData.new()
## Scene used instead of the brick model, such as an imported glTF file.
@export var custom_scene: PackedScene
## Colors of an animal. Used by mounts without a brick model.
@export var creature: BFFigureAppearance

@export_group("Driving")
@export_range(1.0, 60.0, 0.5) var max_speed: float = 14.0
@export_range(1.0, 100.0, 0.5) var acceleration: float = 18.0
## Degrees per second.
@export_range(20.0, 720.0, 5.0) var turn_speed: float = 170.0
## 1 follows the wheels at once, low values slide.
@export_range(0.05, 1.0, 0.05) var grip: float = 0.7
@export_range(1.0, 4.0, 0.1) var boost_factor: float = 1.7
@export_range(0.0, 10.0, 0.1) var boost_seconds: float = 1.5
@export_range(0.0, 30.0, 0.5) var boost_cooldown: float = 3.0
## Mounts and some cars can jump.
@export_range(0.0, 8.0, 0.1) var jump_height: float = 0.0
## Highest flight above the start, in meters.
@export_range(2.0, 200.0, 1.0) var ceiling: float = 30.0
## Damage to things it drives into, in half hearts.
@export_range(0, 40) var ram_damage: int = 1
## Exact damage when the game counts health in numbers. 0 converts the damage above.
@export_range(0, 1000000) var ram_points: int = 0

@export_group("Riders")
@export_range(1, 8) var seats: int = 1
## Riders cannot be seen, for example inside a closed cockpit.
@export var hides_riders: bool = false
## Abilities of the vehicle. Riders count as having them.
@export var grants_tags: Array[StringName] = []

@export_group("Combat")
@export_range(1, 40) var max_hearts: int = 4
## Exact health when the game counts health in numbers. 0 converts the value above.
@export_range(0, 1000000) var health_points: int = 0
@export var immunities: Array[StringName] = []
@export var weapons: Array[BFVehicleWeapon] = []

@export_group("Camera and sound")
## The camera stays behind the vehicle.
@export var chase_camera: bool = true
@export_range(2.0, 40.0, 0.5) var camera_distance: float = 8.0
@export_range(0.5, 20.0, 0.1) var camera_height: float = 3.5
@export var engine_sound: StringName = &"engine"
@export_range(0.3, 3.0, 0.05) var engine_pitch: float = 1.0

@export_group("Transform")
## Another vehicle this one changes into with the swap button.
@export var alternate: StringName = &""

@export_group("Unlocking")
@export var unlock: BFUnlockRule = BFUnlockRule.new()


func has_bricks() -> bool:
	return model != null and model.bricks.size() > 0


## Space the vehicle needs, standing on its origin.
func get_bounds() -> AABB:
	if has_bricks():
		return model.bricks.get_aabb()
	if type == &"core.mount":
		return AABB(Vector3(-0.5, 0.0, -1.1), Vector3(1.0, 1.4, 2.2))
	return AABB(Vector3(-1.0, 0.0, -1.6), Vector3(2.0, 1.2, 3.2))


## Tags of the vehicle including its weapons and its way of moving.
func get_all_tags() -> Array[StringName]:
	var result: Array[StringName] = grants_tags.duplicate()
	for weapon: BFVehicleWeapon in weapons:
		if weapon == null:
			continue
		for tag: StringName in weapon.tags:
			if tag not in result:
				result.append(tag)
	return result


## Flies freely, so everything under open sky can be reached.
func can_fly() -> bool:
	return type in [&"core.air", &"core.space"]


## Problems shown in the Vehicle Editor.
func get_problems() -> PackedStringArray:
	var result: PackedStringArray = PackedStringArray()
	if not has_bricks() and custom_scene == null and type != &"core.mount":
		result.append("The vehicle has no bricks yet.")
	if has_bricks() and not hides_riders:
		for index: int in seats:
			if not model.sockets.has(get_seat_name(index)):
				result.append("Seat %d has no socket '%s'. The rider sits in the middle." % [index + 1, get_seat_name(index)])
	if has_bricks() and type == &"core.ground" and not model.groups.any(func(group: BFPropGroup) -> bool: return String(group.name).begins_with("wheel")):
		result.append("No wheels turn. Select a wheel and use 'Make wheel'.")
	for weapon: BFVehicleWeapon in weapons:
		for muzzle: StringName in weapon.muzzles:
			if not model.sockets.has(muzzle):
				result.append("%s: socket '%s' does not exist." % [weapon.display_name, muzzle])
	if alternate == id and not id.is_empty():
		result.append("A vehicle cannot change into itself.")
	return result


static func get_seat_name(index: int) -> StringName:
	return &"seat" if index == 0 else StringName("seat_%d" % (index + 1))
