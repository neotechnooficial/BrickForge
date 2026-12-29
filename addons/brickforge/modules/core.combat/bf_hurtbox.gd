@tool
class_name BFHurtbox
extends Node3D
## Makes its parent hittable. The box stands on the origin of the parent.

signal hit_received(hit: BFHit)

const GROUP: StringName = &"bf_hurtbox"

var size: Vector3 = Vector3(0.8, 1.9, 0.8)
## Characters on the same team do not hurt each other. Empty for objects.
var team: StringName
var is_priority_target: bool = false
## Returns true when a hit with these tags has an effect: func(tags: Array[StringName]) -> bool.
var filter: Callable
var is_active: bool = true


static func attach(parent: Node3D, box_size: Vector3, on_hit: Callable) -> BFHurtbox:
	var box: BFHurtbox = BFHurtbox.new()
	box.size = box_size
	box.hit_received.connect(on_hit)
	parent.add_child(box)
	return box


func _enter_tree() -> void:
	add_to_group(GROUP)


static func get_all(context: Node) -> Array[BFHurtbox]:
	var result: Array[BFHurtbox] = []
	for node: Node in context.get_tree().get_nodes_in_group(GROUP):
		var box: BFHurtbox = node
		if box.is_active and box.is_visible_in_tree():
			result.append(box)
	return result


func can_be_hurt_by(character: BFCharacter) -> bool:
	return is_active and get_parent() != character and (team.is_empty() or character == null or team != character.team)


func reacts_to(tags: Array[StringName]) -> bool:
	return not filter.is_valid() or bool(filter.call(tags))


func get_center() -> Vector3:
	return global_transform * Vector3(0.0, size.y * 0.5, 0.0)


## Distance from a point to the surface of the box, 0 inside.
func distance_to(point: Vector3) -> float:
	var local: Vector3 = global_transform.affine_inverse() * point - Vector3(0.0, size.y * 0.5, 0.0)
	var outside: Vector3 = (local.abs() - size * 0.5).max(Vector3.ZERO)
	return (global_basis * outside).length()


func receive(hit: BFHit) -> void:
	hit_received.emit(hit)
