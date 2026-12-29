@tool
class_name ExampleClockworkSettings
extends Resource

@export_range(1, 8) var gears: int = 3
## Half hearts the boss loses for every gear.
@export_range(0, 50) var gear_damage: int = 4
## Damage of the cannon in half hearts.
@export_range(1, 100) var cannon_damage: int = 8
