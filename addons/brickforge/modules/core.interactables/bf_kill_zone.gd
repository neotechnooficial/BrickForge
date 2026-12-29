@tool
class_name BFKillZone
extends BFTrigger
## Everybody who enters is defeated.


func _physics_process(_delta: float) -> void:
	if not is_enabled:
		return
	for node: Node in get_tree().get_nodes_in_group(BFCharacter.GROUP):
		var character: BFCharacter = node
		if (character.is_alive() or character.is_down()) and contains(character.global_position):
			character.defeat()
