@tool
class_name BFPressurePad
extends BFInteractable
## Pad that is active while enough characters stand on it.
## Press special next to it to send a partner there.

@export var size: Vector2 = Vector2(1.6, 1.6)
@export_range(1, 8) var needed: int = 1
## Stays active after the first time.
@export var stays_on: bool = false
@export var color: Color = Color("4a90d9")
## Push blocks and carried items count too.
@export var accepts_objects: bool = true

var is_on: bool = false
var _plate: Node3D


func _ready() -> void:
	use_animation = &"use"
	add_child(BFShape.brick(Vector3(size.x + 0.2, 0.04, size.y + 0.2), Color("3a3f46"), false))
	_plate = BFShape.brick(Vector3(size.x, 0.12, size.y), color, false)
	add_child(_plate)
	if needed > 1:
		add_child(BFShape.label(str(needed), 0.5))


func is_on_pad(point: Vector3) -> bool:
	var local: Vector3 = global_transform.affine_inverse() * point
	return absf(local.x) < size.x * 0.5 and absf(local.z) < size.y * 0.5 and local.y > -0.3 and local.y < 0.8


func count_characters() -> int:
	var count: int = 0
	for node: Node in get_tree().get_nodes_in_group(BFCharacter.GROUP):
		var character: BFCharacter = node
		if character.team == &"hero" and character.is_alive() and is_on_pad(character.global_position) and required.matches(character.get_tags()):
			count += 1
	if accepts_objects and level != null:
		for object: BFLevelObject in level.get_objects().values():
			if (object is BFPushBlock or object is BFCarryItem) and is_on_pad(object.global_position):
				count += 1
	return count


func _physics_process(_delta: float) -> void:
	if not is_enabled or (is_on and stays_on):
		return
	var pressed: bool = count_characters() >= needed
	if pressed == is_on:
		return
	is_on = pressed
	_plate.position.y = -0.08 if is_on else 0.0
	BFAudio.get_default().play_at(&"switch", global_position, 1.0 if is_on else 0.7)
	if is_on:
		activate()
	else:
		close_targets()
		send(&"released")


## Only useful when a partner is free.
func can_use(character: BFCharacter) -> bool:
	return not is_on and is_enabled and is_in_range(character) and _find_partner(character) != null


func _find_partner(character: BFCharacter) -> BFCharacter:
	if level == null or character.get_player() == null:
		return null
	for other: BFCharacter in level.get_party():
		if other != character and other.get_player() == null and other.is_alive() and required.matches(other.get_tags()) and not is_on_pad(other.global_position):
			return other
	return null


func _on_begin(character: BFCharacter) -> void:
	var partner: BFCharacter = _find_partner(character)
	character.stop_using()
	character.play_action(&"shoot", 0.4)
	level.get_partner_brain().order(partner, self)
	BFVfx.get_default().ring(global_position, Color.WHITE, 1.2)


func get_logic_events() -> Array[StringName]:
	return [&"activated", &"released"]
