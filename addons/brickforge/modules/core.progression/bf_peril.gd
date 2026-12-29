@tool
class_name BFPeril
extends BFInteractable
## A character in peril. Players free them with special, or by destroying what holds them.

@export var type_id: StringName = &"core.peril"
## Who needs help.
@export var character: StringName = &""
@export_enum("cage", "ropes", "nothing") var trap: String = "cage"
@export_range(0.2, 10.0, 0.1) var free_seconds: float = 1.2
@export var studs: int = 500

var _figure: BFCharacterVisual
var _model: BFCharacter
var _trap: Node3D
var _progress: float = 0.0


func _ready() -> void:
	use_animation = &"force"
	var def: BFCharacterDef = BF.api.content.get_item(&"characters", character) as BFCharacterDef
	if def == null:
		def = BFCharacterDef.new()
	_model = BFCharacter.create(def)
	_model.is_posing = true
	_figure = BFCharacterVisual.create_for(_model)
	add_child(_figure)
	if trap != "nothing":
		_trap = Node3D.new()
		add_child(_trap)
		var count: int = 8 if trap == "cage" else 3
		for index: int in count:
			if trap == "cage":
				var angle: float = TAU * index / count
				var bar: MeshInstance3D = BFShape.cylinder(0.05, 2.4, Color("6d7480"))
				bar.position = Vector3(cos(angle), 1.2, sin(angle)) * Vector3(0.75, 1.0, 0.75)
				_trap.add_child(bar)
			else:
				var ring: TorusMesh = TorusMesh.new()
				ring.inner_radius = 0.36
				ring.outer_radius = 0.44
				_trap.add_child(BFShape.mesh(ring, Color("b08040"), Vector3.UP * (0.7 + index * 0.18)))


func _process(delta: float) -> void:
	if is_instance_valid(_model):
		_figure.update_pose(_model, delta)
		if randf() < delta * 0.4:
			_figure.play_action(&"scared", 1.0)


func _exit_tree() -> void:
	if is_queued_for_deletion() and is_instance_valid(_model):
		_model.free()


func _on_hold(user: BFCharacter, delta: float) -> void:
	_progress += delta / free_seconds
	if _progress >= 1.0:
		free_character(user)


func free_character(by: BFCharacter = null) -> void:
	if not is_enabled:
		return
	is_enabled = false
	release_users()
	if _trap != null:
		_trap.queue_free()
		BFVfx.get_default().brick_burst(global_position + Vector3.UP, [Color("6d7480")], 10)
	var is_new: bool = BFSession.current == null or not BFSession.current.is_known(type_id, String(object_name))
	if BFSession.current != null:
		BFSession.current.collect(type_id, String(object_name))
	if BFStudField.current != null:
		BFStudField.current.drop(global_position + Vector3.UP, studs)
	_figure.play_action(&"celebrate", 1.4)
	BFAudio.get_default().play(&"collect")
	BF.api.events.emit(&"collectible_found", {&"type": type_id, &"key": String(object_name), &"reward": &"", &"character": by, &"is_new": is_new})
	activate(by)
	send(&"rescued")
	get_tree().create_timer(1.6, false).timeout.connect(func() -> void:
		BFVfx.get_default().sparkle(global_position + Vector3.UP, Color.WHITE, 24)
		queue_free())


func get_logic_events() -> Array[StringName]:
	return [&"rescued", &"activated"]


func run_action(action: StringName, argument: Variant = null) -> void:
	if action == &"activate":
		free_character()
	else:
		super(action, argument)


func describe_for_solver(info: BFSolveInfo) -> void:
	info.required = required
	info.reach = radius
	info.events = [&"rescued", &"activated"]
	info.collectible = type_id
	info.key = String(object_name)
	info.studs = studs
