@tool
class_name ExampleLevelingSettings
extends Resource

## Experience for an enemy without its own value.
@export_range(0, 1000) var default_xp: int = 10
@export_range(0, 10000) var boss_xp: int = 200
## Experience needed for level 2.
@export_range(1, 10000) var first_level_xp: int = 50
## Every level needs this many times more than the one before.
@export_range(1.0, 3.0, 0.05) var growth: float = 1.35
@export_range(2, 100) var max_level: int = 20
## One more half heart of damage every this many levels. 0 never.
@export_range(0, 20) var levels_per_damage: int = 4


## Experience needed in total to reach a level.
func xp_for_level(level: int) -> int:
	var total: float = 0.0
	for step: int in range(1, level):
		total += first_level_xp * pow(growth, step - 1)
	return roundi(total)


func level_for_xp(xp: int) -> int:
	var level: int = 1
	while level < max_level and xp >= xp_for_level(level + 1):
		level += 1
	return level


func get_bonus_damage(level: int) -> int:
	@warning_ignore("integer_division")
	return (level - 1) / levels_per_damage if levels_per_damage > 0 else 0
