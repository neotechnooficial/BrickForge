@tool
class_name BFTrigger
extends BFLevelObject
## Invisible area that tells the Logic Graph who enters.

@export var size: Vector3 = Vector3(3.0, 3.0, 3.0)
@export var required: BFTagRequirement = BFTagRequirement.new()
## Only characters of players count.
@export var players_only: bool = true
@export var only_once: bool = true
@export var opens: Array[StringName] = []

var _inside: Dictionary[BFCharacter, bool] = {}


func contains(point: Vector3) -> bool:
	var local: Vector3 = global_transform.affine_inverse() * point
	return absf(local.x) <= size.x * 0.5 and absf(local.z) <= size.z * 0.5 and local.y >= -0.5 and local.y <= size.y


func _physics_process(_delta: float) -> void:
	if not is_enabled:
		return
	for node: Node in get_tree().get_nodes_in_group(BFCharacter.GROUP):
		var character: BFCharacter = node
		if character.team != &"hero" or (players_only and character.get_player() == null) or not required.matches(character.get_tags()):
			continue
		var is_in: bool = character.is_alive() and contains(character.global_position)
		if is_in == _inside.get(character, false):
			continue
		_inside[character] = is_in
		if is_in:
			entered(character)
			if only_once:
				is_enabled = false
				return
		else:
			send(&"exited", {&"character": character})


func entered(character: BFCharacter) -> void:
	send(&"entered", {&"character": character})
	for target_name: StringName in opens:
		var target: BFLevelObject = level.find_object(target_name) if level != null else null
		if target != null:
			target.run_action(&"open")


func get_logic_events() -> Array[StringName]:
	return [&"entered", &"exited"]


func describe_for_solver(info: BFSolveInfo) -> void:
	info.reach = maxf(maxf(size.x, size.z) * 0.5, 0.5)
	info.reach_down = size.y
	info.events = [&"entered", &"exited"]
