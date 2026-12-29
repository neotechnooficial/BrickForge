@tool
class_name BFPeacefulPartner
extends BFPartnerBehavior
## Follows and helps, but never starts a fight.


func _init() -> void:
	fight_distance = 0.0
