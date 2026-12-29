@tool
class_name BFNoDefeatObjective
extends BFObjectiveRule
## Challenge: finish the level without losing all hearts.


func is_met_at_end() -> bool:
	return level.session.deaths == 0
