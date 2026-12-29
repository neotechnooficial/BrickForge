@tool
class_name BFLever
extends BFInteractable
## Lever or switch. Every use turns it on or off. Switching off closes what it opened.

@export var color: Color = Color("d23b3b")
@export var is_on: bool = false
## Can only be switched on once.
@export var only_once: bool = false

var _handle: Node3D


func _ready() -> void:
	if prop.is_empty():
		add_child(BFShape.brick(Vector3(0.8, 0.32, 0.8), Color("5a5f66"), false))
		add_child(BFShape.body(Vector3(0.8, 0.32, 0.8), BF.LAYER_OBJECTS))
		_handle = Node3D.new()
		_handle.position.y = 0.3
		_handle.add_child(BFShape.cylinder(0.06, 0.8, Color("a0a5a9")))
		var knob: SphereMesh = SphereMesh.new()
		knob.radius = 0.13
		knob.height = 0.26
		_handle.add_child(BFShape.mesh(knob, color, Vector3(0.0, 0.85, 0.0)))
		add_child(_handle)
	else:
		show_body(Vector3.ONE, color)
	_turn(true)


func _on_begin(character: BFCharacter) -> void:
	set_on(not is_on, character)


func set_on(value: bool, character: BFCharacter = null) -> void:
	if value == is_on:
		return
	is_on = value
	BFAudio.get_default().play_at(&"switch", global_position)
	_turn(false)
	if is_on:
		activate(character)
		send(&"turned_on")
		if only_once:
			is_enabled = false
			release_users()
	else:
		close_targets()
		send(&"turned_off")


func _turn(immediately: bool) -> void:
	if _handle != null:
		create_tween().tween_property(_handle, ^"rotation:z", -0.7 if is_on else 0.7, 0.0 if immediately else 0.2)


func get_logic_events() -> Array[StringName]:
	return [&"activated", &"turned_on", &"turned_off"]


func get_logic_actions() -> Array[StringName]:
	var actions: Array[StringName] = super()
	actions.append_array([&"turn_on", &"turn_off"])
	return actions


func run_action(action: StringName, argument: Variant = null) -> void:
	match action:
		&"turn_on":
			set_on(true)
		&"turn_off":
			set_on(false)
		_:
			super(action, argument)
