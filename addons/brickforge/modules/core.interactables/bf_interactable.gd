@tool
class_name BFInteractable
extends BFLevelObject
## Base class of things characters use with the special button.

const GROUP: StringName = &"bf_interactable"

@export var required: BFTagRequirement = BFTagRequirement.new()
@export_range(0.5, 8.0, 0.1) var radius: float = 1.7
@export_file("*.tres") var prop: String = ""
## Doors, platforms and other objects to open when this is activated.
@export var opens: Array[StringName] = []
## Objects that stay hidden until this is activated.
@export var reveals: Array[StringName] = []

## Pose of the character while using it: "use", "build", "force", "dig" or "push".
var use_animation: StringName = &"use"
var users: Array[BFCharacter] = []
## The higher one is used when several are in reach.
var use_priority: float = 0.0

var _has_hidden: bool = false


func _enter_tree() -> void:
	add_to_group(GROUP)
	if not _has_hidden:
		_has_hidden = true
		show_revealed.call_deferred(false)


## Shows or hides everything in [member reveals].
func show_revealed(shown: bool) -> void:
	for target_name: StringName in reveals:
		var target: BFLevelObject = level.find_object(target_name) if level != null else null
		if target != null:
			target.set_present(shown)


static func get_all(context: Node) -> Array[BFInteractable]:
	var result: Array[BFInteractable] = []
	for node: Node in context.get_tree().get_nodes_in_group(GROUP):
		var item: BFInteractable = node
		if item.is_enabled and item.is_visible_in_tree():
			result.append(item)
	return result


static func find_best(character: BFCharacter) -> BFInteractable:
	var best: BFInteractable = null
	var best_score: float = INF
	for item: BFInteractable in get_all(character):
		if not item.can_use(character):
			continue
		var offset: Vector3 = item.get_use_point(character) - character.global_position
		offset.y = 0.0
		var score: float = offset.length() - character.facing.dot(offset.normalized()) * 0.6 - item.use_priority
		if score < best_score:
			best = item
			best_score = score
	return best


## Character -> object that it could not use.
static var last_refused: Dictionary[BFCharacter, BFInteractable] = {}
static var _refused_at: int = 0


static func was_refused(character: BFCharacter) -> bool:
	return is_instance_valid(last_refused.get(character)) and Time.get_ticks_msec() - _refused_at < 5000 and last_refused[character].is_in_range(character)


## Tells the HUD which ability is missing for the closest object.
static func explain_refusal(character: BFCharacter) -> void:
	for item: BFInteractable in get_all(character):
		if item.is_in_range(character) and not item.required.matches(character.get_tags()):
			last_refused[character] = item
			_refused_at = Time.get_ticks_msec()
			BF.api.events.emit(&"interactable_refused", {&"interactable": item, &"character": character})
			BFAudio.get_default().play_at(&"denied", character.global_position)
			character.play_action(&"scratch", 0.8)
			return


## Shows the chosen prop, or [param fallback] when there is none.
func show_body(size: Vector3, color: Color, solid: bool = true, fallback: Node3D = null) -> Node3D:
	var node: Node3D = fallback
	if fallback == null or not prop.is_empty():
		node = BFObjectVisuals.make(prop, size, color)
		if fallback != null:
			fallback.free()
	add_child(node)
	if solid:
		add_child(BFObjectVisuals.make_body(prop, size, BF.LAYER_OBJECTS))
	return node


func get_use_point(_character: BFCharacter) -> Vector3:
	return global_position


func is_in_range(character: BFCharacter) -> bool:
	var offset: Vector3 = get_use_point(character) - character.global_position
	return absf(offset.y) < 2.5 and Vector2(offset.x, offset.z).length() <= radius + character.def.radius


func can_use(character: BFCharacter) -> bool:
	return is_enabled and is_in_range(character) and required.matches(character.get_tags())


## True when enough characters or players work together.
func is_group_ready() -> bool:
	return required.is_met_by(users)


func use_begin(character: BFCharacter) -> void:
	if character not in users:
		users.append(character)
	character.face_towards(get_use_point(character))
	if required.buddy_count > 1 and level != null:
		_call_helpers(character)
	_on_begin(character)


## Partners without a player come and help.
func _call_helpers(character: BFCharacter) -> void:
	var brain: BFPartnerBrain = level.get_partner_brain()
	if brain == null:
		return
	var missing: int = required.buddy_count - users.size()
	for other: BFCharacter in level.get_party():
		if missing > 0 and other != character and other.get_player() == null and other.is_alive() and required.matches(other.get_tags()):
			brain.help(other, self)
			missing -= 1


func use_hold(character: BFCharacter, delta: float) -> void:
	_on_hold(character, delta)


func use_end(character: BFCharacter) -> void:
	users.erase(character)
	_on_end(character)


## Call when the object has done its job.
func activate(character: BFCharacter = null) -> void:
	BF.api.events.emit(&"interactable_activated", {&"interactable": self, &"character": character})
	show_revealed(true)
	send(&"activated", {&"character": character})
	for target_name: StringName in opens:
		var target: BFLevelObject = level.find_object(target_name) if level != null else null
		if target != null:
			target.run_action(&"open")


## Closes everything in [member opens].
func close_targets() -> void:
	for target_name: StringName in opens:
		var target: BFLevelObject = level.find_object(target_name) if level != null else null
		if target != null:
			target.run_action(&"close")


## Lets go of all users, for example when the work is finished.
func release_users() -> void:
	for character: BFCharacter in users.duplicate():
		character.stop_using()


func get_logic_events() -> Array[StringName]:
	return [&"activated"]


func get_logic_actions() -> Array[StringName]:
	var actions: Array[StringName] = super()
	actions.append(&"activate")
	return actions


func run_action(action: StringName, argument: Variant = null) -> void:
	if action == &"activate":
		activate()
	else:
		super(action, argument)


func _on_begin(_character: BFCharacter) -> void:
	pass


func _on_hold(_character: BFCharacter, _delta: float) -> void:
	pass


func _on_end(_character: BFCharacter) -> void:
	pass
