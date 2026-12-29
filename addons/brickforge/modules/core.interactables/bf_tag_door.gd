@tool
class_name BFTagDoor
extends BFBlock
## Door that opens for characters with the right ability, and closes behind them.

@export var required: BFTagRequirement = BFTagRequirement.new()
@export var open_radius: float = 2.4
@export var closes_again: bool = true


func _physics_process(delta: float) -> void:
	super(delta)
	if not is_enabled:
		return
	var wanted: bool = false
	for node: Node in get_tree().get_nodes_in_group(BFCharacter.GROUP):
		var character: BFCharacter = node
		if character.team != &"hero" or not character.is_alive():
			continue
		var offset: Vector3 = character.global_position - _home
		if Vector2(offset.x, offset.z).length() < open_radius and required.matches(character.get_tags()):
			wanted = true
	if wanted:
		open()
	elif closes_again:
		close()


func describe_for_solver(info: BFSolveInfo) -> void:
	super(info)
	info.required = required
	info.reach = 3.0
	info.opens = [info.name]
