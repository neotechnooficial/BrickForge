@tool
class_name BFGuide
extends Node
## Ghost studs fly to the objective when players make no progress for a while.

var _level: BFLevel
var _wait: float = 0.0
var _seconds: float = 0.0
var _next: float = 0.0


func _init(level: BFLevel) -> void:
	_level = level


func _ready() -> void:
	_seconds = BFEconomySettings.get_current().guide_after_seconds
	_wait = _seconds
	_level.objectives.changed.connect(func() -> void: _wait = _seconds)


func _physics_process(delta: float) -> void:
	if _seconds <= 0.0:
		return
	_wait -= delta
	_next -= delta
	if _wait > 0.0 or _next > 0.0:
		return
	_next = 2.5
	show_way()


func show_way() -> bool:
	for entry: BFObjectiveTracker.Entry in _level.objectives.get_active():
		var goal: BFLevelObject = _level.find_object(entry.data.target)
		if goal == null:
			continue
		for player: BFPlayer in BF.api.players.get_players():
			if is_instance_valid(player.active_character):
				var from: Vector3 = (player.active_character as Node3D).global_position + Vector3.UP * 0.8
				_fly(from, goal.global_position + Vector3.UP * 0.8)
		return true
	return false


func _fly(from: Vector3, to: Vector3) -> void:
	var way: Vector3 = (to - from).limit_length(9.0)
	for index: int in 6:
		var stud: MeshInstance3D = BFShape.mesh(BFStudKind.get_mesh(), Color(0.8, 0.95, 1.0, 0.7), Vector3.ZERO, true)
		stud.scale = Vector3.ONE * 0.6
		_level.add_effect(stud)
		stud.global_position = from
		var tween: Tween = stud.create_tween()
		tween.tween_interval(index * 0.12)
		tween.tween_property(stud, ^"global_position", from + way + Vector3.UP * sin(index) * 0.2, 1.3).set_trans(Tween.TRANS_SINE)
		tween.tween_callback(stud.queue_free)
