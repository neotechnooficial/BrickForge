@tool
class_name BFHoldSwitch
extends BFInteractable
## Hold special for some time to finish it: repair, pull a heavy handle, open a valve, dig or read.

@export_range(0.1, 20.0, 0.1) var seconds: float = 1.5
@export var size: Vector3 = Vector3(0.8, 1.28, 0.8)
@export var color: Color = Color("e07b39")
@export_enum("use", "push", "dig", "force", "build") var animation: String = "use"
## Works again after this many seconds. 0 works only once.
@export var reset_seconds: float = 0.0
## Falls apart when it is finished.
@export var breaks: bool = false
@export var studs: int = 0

var progress: float = 0.0
var _visual: Node3D
var _tick: float = 0.0


func _ready() -> void:
	use_animation = StringName(animation)
	_visual = show_body(size, color)


func _on_hold(character: BFCharacter, delta: float) -> void:
	if not is_group_ready():
		return
	progress += delta / seconds
	_tick += delta
	_visual.position = Vector3(sin(progress * 60.0) * 0.03, 0.0, 0.0)
	if _tick > 0.25:
		_tick = 0.0
		BFAudio.get_default().play_at(&"build", global_position, 0.6 + progress * 0.6)
		BFVfx.get_default().sparkle(global_position + Vector3.UP * size.y * 0.6, color, 3)
	if progress >= 1.0:
		complete(character)


func complete(character: BFCharacter = null) -> void:
	progress = 0.0
	is_enabled = false
	_visual.position = Vector3.ZERO
	release_users()
	BFAudio.get_default().play_at(&"build_done", global_position)
	if studs > 0 and BFStudField.current != null:
		BFStudField.current.drop(global_position + Vector3.UP * size.y, studs)
	activate(character)
	if breaks:
		BFVfx.get_default().brick_burst(global_position + Vector3.UP * size.y * 0.5, BFObjectVisuals.get_colors(prop, color), 10)
		queue_free()
	elif reset_seconds > 0.0:
		await get_tree().create_timer(reset_seconds).timeout
		is_enabled = true


func run_action(action: StringName, argument: Variant = null) -> void:
	if action == &"activate":
		complete()
	else:
		super(action, argument)
