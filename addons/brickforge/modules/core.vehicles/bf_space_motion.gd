@tool
class_name BFSpaceMotion
extends BFAirMotion
## Spaceships. Nothing pulls them down, and they drift.


func _init() -> void:
	climb_factor = 0.6
	falls_without_driver = false
