@tool
class_name BFScanAbility
extends BFAbility
## Shows hidden objects near the character while it is on. Use the tags see_invisible, x_ray or sonar.

@export var radius: float = 9.0
@export var color: Color = Color(0.6, 1.0, 0.8)

var _wait: float = 0.0


func _init() -> void:
	activation = Activation.TOGGLE


func on_hold(ctx: BFAbilityContext, delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.8
	ctx.get_vfx().ring(ctx.character.global_position, color, radius, 0.7)
	ctx.play_sound(&"scan")
	for node: Node in ctx.character.get_tree().get_nodes_in_group(&"bf_hidden"):
		if (node as Node3D).global_position.distance_to(ctx.character.global_position) <= radius:
			node.call(&"scan", ctx.character, 1.2)
