@tool
class_name BFShootTarget
extends BFLevelObject
## Target that must be hit from a distance.

@export var opens: Array[StringName] = []
@export_range(1, 20) var hits: int = 1
## Empty accepts every shot.
@export var needed_tag: StringName = &""
## All targets with the same group must be hit.
@export var target_group: StringName = &""

var is_hit: bool = false
var _disc: Node3D


func _ready() -> void:
	add_to_group(&"bf_shoot_target")
	_disc = Node3D.new()
	add_child(_disc)
	for ring: int in 3:
		var disc: MeshInstance3D = BFShape.cylinder(0.5 - ring * 0.16, 0.08 + ring * 0.03, Color("d23b3b") if ring % 2 == 0 else Color.WHITE)
		disc.rotation.x = PI * 0.5
		disc.position = Vector3(0.0, 0.5, 0.0)
		_disc.add_child(disc)
	var box: BFHurtbox = BFHurtbox.attach(self, Vector3(1.0, 1.0, 0.4), _on_hit)
	box.is_priority_target = true
	box.filter = func(tags: Array[StringName]) -> bool: return not is_hit and (needed_tag.is_empty() or needed_tag in tags) and &"melee" not in tags


func _on_hit(hit: BFHit) -> void:
	if is_hit or not is_enabled or not hit.is_projectile or (not needed_tag.is_empty() and needed_tag not in hit.tags):
		return
	hits -= 1
	BFAudio.get_default().play_at(&"hit", global_position, 1.5)
	if hits > 0:
		return
	is_hit = true
	create_tween().tween_property(_disc, ^"rotation:x", -PI * 0.5, 0.25)
	if not target_group.is_empty():
		for node: Node in get_tree().get_nodes_in_group(&"bf_shoot_target"):
			var other: BFShootTarget = node
			if other.target_group == target_group and not other.is_hit:
				return
	BFAudio.get_default().play_at(&"build_done", global_position)
	send(&"activated", {&"character": hit.source})
	for target_name: StringName in opens:
		var target: BFLevelObject = level.find_object(target_name) if level != null else null
		if target != null:
			target.run_action(&"open")


func get_logic_events() -> Array[StringName]:
	return [&"activated"]


func describe_for_solver(info: BFSolveInfo) -> void:
	info.required = BFSolveInfo.tag(needed_tag)
	info.reach = 14.0
	info.reach_up = 12.0
	info.reach_down = 12.0
