@tool
class_name BFRandomEvent
extends BFLevelObject
## Now and then something happens here: a rain of studs, or a gang of troublemakers.

@export_enum("stud rain", "ambush", "only signal") var happening: String = "stud rain"
@export var enemy: StringName = &""
@export_range(1, 12) var count: int = 3
@export var studs: int = 1000
@export var message: String = ""
@export_range(5.0, 900.0, 1.0) var every_seconds: float = 90.0
## Only while a player is this close.
@export_range(5.0, 100.0, 1.0) var near_distance: float = 25.0

var _wait: float = 0.0


func _ready() -> void:
	_wait = every_seconds * randf_range(0.3, 1.0)


func _physics_process(delta: float) -> void:
	if level == null or not is_enabled or Engine.is_editor_hint():
		return
	_wait -= delta
	if _wait <= 0.0 and level.get_nearest_character(global_position, near_distance) != null:
		_wait = every_seconds * randf_range(0.7, 1.3)
		happen()


func happen() -> void:
	if not message.is_empty():
		BFHud.show_message(tr(message))
	match happening:
		"stud rain":
			if BFStudField.current != null:
				BFStudField.current.drop(global_position + Vector3.UP * 3.0, studs)
		"ambush":
			var data: BFObjectData = BFObjectData.make(&"core.enemy", "", global_position, {&"enemy": enemy, &"count": count})
			level.spawn_object(data)
	send(&"started")


func get_logic_events() -> Array[StringName]:
	return [&"started"]


func get_logic_actions() -> Array[StringName]:
	var actions: Array[StringName] = super()
	actions.append(&"start")
	return actions


func run_action(action: StringName, argument: Variant = null) -> void:
	if action == &"start":
		happen()
	else:
		super(action, argument)
