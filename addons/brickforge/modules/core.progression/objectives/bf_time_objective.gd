@tool
class_name BFTimeObjective
extends BFObjectiveRule
## Challenge: finish the level within "amount" seconds.


func is_met_at_end() -> bool:
	return level.session.seconds <= data.amount
