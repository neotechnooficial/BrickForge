@tool
class_name BFVehicleWeapon
extends Resource
## A weapon of a vehicle. The attack button uses the first weapon that works on the target.

@export var display_name: String = "Cannon"
## Ability tags, such as "explosive" for missiles that break silver objects.
@export var tags: Array[StringName] = []
@export_range(0, 40) var damage: int = 2
## Exact damage when the game counts health in numbers. 0 converts the damage above.
@export_range(0, 1000000) var damage_points: int = 0
@export_range(0.05, 10.0, 0.05) var cooldown: float = 0.25
@export var speed: float = 34.0
@export var range_in_meters: float = 40.0
## Above 0 the shot explodes.
@export_range(0.0, 10.0, 0.1) var blast_radius: float = 0.0
## Turns towards its target while flying.
@export var is_homing: bool = false
@export var color: Color = Color("ff5030")
@export_range(0.05, 1.0, 0.01) var size: float = 0.16
@export var sound: StringName = &"shoot"
## Sockets the shots leave from, one after another. Empty uses the front.
@export var muzzles: Array[StringName] = []
