@tool
class_name BFHidden
extends BFLevelObject
## Hides other objects until a character with the right vision comes near or scans.

@export var targets: Array[StringName] = []
@export var needed_tag: StringName = &"see_invisible"
@export var radius: float = 8.0
## Once found, the objects stay visible.
@export var stays_visible: bool = false

var is_revealed: bool = false
var _seen_for: float = 0.0


func _ready() -> void:
	add_to_group(&"bf_hidden")
	_apply.call_deferred()


## Called by [BFScanAbility].
func scan(character: BFCharacter, seconds: float) -> void:
	if is_enabled and character.has_tag(needed_tag):
		_seen_for = maxf(_seen_for, seconds)


func _physics_process(delta: float) -> void:
	_seen_for -= delta
	if is_revealed and stays_visible:
		return
	var seen: bool = _seen_for > 0.0
	if not seen and is_enabled:
		for node: Node in get_tree().get_nodes_in_group(BFCharacter.GROUP):
			var character: BFCharacter = node
			# Only the character that is played counts; scanners need their ability to be on.
			if character.get_player() != null and character.has_tag(needed_tag) and character.global_position.distance_to(global_position) <= radius and not _needs_scan(character):
				seen = true
	if seen != is_revealed:
		is_revealed = seen
		_apply()
		if seen:
			BFVfx.get_default().sparkle(global_position + Vector3.UP, Color(0.8, 0.95, 1.0), 20)
			send(&"revealed")


func _needs_scan(character: BFCharacter) -> bool:
	for ability: BFAbility in character.abilities:
		if ability is BFScanAbility and needed_tag in ability.grants_tags:
			return true
	return false


func _apply() -> void:
	for target_name: StringName in targets:
		var target: BFLevelObject = level.find_object(target_name) if level != null else null
		if target != null:
			target.set_present(is_revealed)


func get_logic_events() -> Array[StringName]:
	return [&"revealed"]


func describe_for_solver(info: BFSolveInfo) -> void:
	info.required = BFSolveInfo.tag(needed_tag)
	info.reach = radius
	info.reach_up = 10.0
	info.reveals = targets
