@tool
class_name BFQuestItem
extends BFLevelObject
## Something to find for a quest. Add it to "Shows" of the quest, so it is there only during the quest.

@export_file("*.tres") var prop: String = ""
@export var size: Vector3 = Vector3(0.6, 0.6, 0.6)
@export var color: Color = Color("ff9ecd")
@export_range(0.5, 4.0, 0.1) var radius: float = 1.2

var _body: Node3D
var _clock: float = 0.0
var _is_taken: bool = false


func _ready() -> void:
	_body = BFObjectVisuals.make(prop, size, color)
	add_child(_body)
	add_child(BFShape.cylinder(0.5, 0.05, Color(1.0, 0.9, 0.4, 0.6), true))


func _physics_process(delta: float) -> void:
	_clock += delta
	_body.position.y = 0.35 + sin(_clock * 2.5) * 0.12
	_body.rotation.y = _clock
	if level == null or _is_taken or not is_enabled or Engine.is_editor_hint():
		return
	var finder: BFCharacter = level.get_nearest_character(global_position, radius)
	if finder != null and finder.get_player() != null:
		_is_taken = true
		BFVfx.get_default().sparkle(global_position + Vector3.UP * 0.5, color, 20)
		BFAudio.get_default().play_at(&"collect", global_position)
		send(&"collected", {&"character": finder})
		set_present(false)


func get_logic_events() -> Array[StringName]:
	return [&"collected"]


func run_action(action: StringName, argument: Variant = null) -> void:
	if action == &"reset":
		_is_taken = false
	else:
		super(action, argument)


func describe_for_solver(info: BFSolveInfo) -> void:
	info.required = BFTagRequirement.new()
	info.reach = radius
	info.events = [&"collected"]
	info.disappears = true
