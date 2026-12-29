@tool
class_name BFFinisherPoint
extends BFInteractable
## Appears at a beaten boss. Special starts the mini-game for the last blow.

var boss: BFBoss


func _init() -> void:
	radius = 3.0


func can_use(character: BFCharacter) -> bool:
	return character.get_player() != null and super(character)


func _on_begin(character: BFCharacter) -> void:
	character.stop_using()
	is_enabled = false
	boss.start_finisher(character)
