@tool
class_name BFMoveState
extends RefCounted
## Working memory of the movement controller for one character.

var coyote: float = 0.0
var jump_buffer: float = 0.0
var jumps_used: int = 0
var regrab_time: float = 0.0
## Climbing surface: any node; its +Z axis points away from the wall.
var surface: Node3D
var surface_size: Vector2
## Water the character is in.
var water: Node3D
var water_level: float = 0.0
var ledge_point: Vector3
var swing_angle: float = 0.0
var swing_speed: float = 0.0
var travel_path: PackedVector3Array = PackedVector3Array()
var travel_speed: float = 8.0
var travel_done: Callable
var dodge_time: float = 0.0
