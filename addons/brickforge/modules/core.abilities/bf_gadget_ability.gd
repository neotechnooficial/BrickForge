@tool
class_name BFGadgetAbility
extends BFAbility
## Gives ability tags and nothing else. Use it for flight, gliding, grapple hooks, shovels, hacking tools and similar:
## the obstacles and the movement system react to the tags.


func _init() -> void:
	activation = Activation.PASSIVE
