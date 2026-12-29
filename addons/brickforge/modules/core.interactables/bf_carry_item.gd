@tool
class_name BFCarryItem
extends BFInteractable
## Key, battery, part or barrel that a character carries. Special puts it down, attack throws it.

## Slots accept items with the same kind.
@export var kind: StringName = &"key"
@export var size: Vector3 = Vector3(0.6, 0.48, 0.6)
@export var color: Color = Color("f2cd37")
@export var throw_damage: int = 2

var carrier: BFCharacter
var _velocity: Vector3 = Vector3.ZERO
var _is_flying: bool = false
var _held_seconds: float = 0.0


func _ready() -> void:
	show_body(size, color, false)


func can_use(character: BFCharacter) -> bool:
	return carrier == null and character.carried == null and not _is_flying and super(character)


func _on_begin(character: BFCharacter) -> void:
	character.stop_using()
	carrier = character
	_held_seconds = 0.0
	character.carried = self
	BFAudio.get_default().play_at(&"build", global_position, 0.7)
	send(&"picked_up", {&"character": character})


func _physics_process(delta: float) -> void:
	if carrier != null:
		if not is_instance_valid(carrier) or not carrier.is_alive():
			_let_go(Vector3.ZERO)
			return
		global_position = carrier.global_position + Vector3.UP * (carrier.def.height + 0.05)
		_held_seconds += delta
		# The press that picked it up does not count.
		if _held_seconds < 0.1:
			return
		if carrier.intent.is_pressed(&"attack"):
			_let_go(carrier.facing * 9.0 + Vector3.UP * 4.0)
		elif carrier.intent.is_pressed(&"special") and carrier.busy_with == null and BFInteractable.find_best(carrier) == null:
			_let_go(carrier.facing * 1.5)
		return
	if not _is_flying:
		return
	_velocity.y -= 20.0 * delta
	var next: Vector3 = global_position + _velocity * delta
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.2, next, BF.LAYER_WORLD | BF.LAYER_OBJECTS)
	var found: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if found.is_empty():
		global_position = next
		if global_position.y < -40.0:
			queue_free()
		return
	var normal: Vector3 = found["normal"]
	global_position = found["position"]
	if _velocity.length() > 6.0:
		(BF.service(&"combat") as BFCombatSystem).hit_area(global_position, 1.0, BFHit.make(null, throw_damage, [&"melee"] as Array[StringName]))
	if normal.y > 0.6:
		_is_flying = false
	else:
		_velocity = _velocity.bounce(normal) * 0.3


func _let_go(velocity: Vector3) -> void:
	if is_instance_valid(carrier):
		carrier.carried = null
		if velocity != Vector3.ZERO:
			global_position = carrier.global_position + carrier.facing * 0.7 + Vector3.UP * 1.0
	carrier = null
	_velocity = velocity
	_is_flying = true


## Called by a slot that takes the item.
func take() -> void:
	if is_instance_valid(carrier):
		carrier.carried = null
	carrier = null
	is_enabled = false


func get_logic_events() -> Array[StringName]:
	return [&"activated", &"picked_up"]


func describe_for_solver(info: BFSolveInfo) -> void:
	info.set_meta(&"item_kind", kind)
	info.events = [&"picked_up"]
