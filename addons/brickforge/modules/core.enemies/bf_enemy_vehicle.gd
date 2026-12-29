@tool
class_name BFEnemyVehicle
extends BFVehicle
## A vehicle driven by an enemy. It chases heroes and shoots.

@export var enemy: StringName = &""
@export_range(2.0, 100.0, 1.0) var sight: float = 30.0
## Tries to stay this far away.
@export_range(1.0, 40.0, 0.5) var keep_distance: float = 9.0
@export var studs: int = 500

var pilot: BFCharacter

var _burst: float = 0.0


func _init() -> void:
	can_leave = false
	respawn_seconds = 0.0


func _ready() -> void:
	super()
	if level == null or Engine.is_editor_hint() or def == null:
		return
	var source: BFEnemyDef = BF.api.content.get_item(&"enemies", enemy) as BFEnemyDef
	pilot = BFEnemyBrain.make_character(source.figure if source != null else BFCharacterDef.new(), enemy)
	level.add_effect.call_deferred(pilot)
	_start.call_deferred()


func _start() -> void:
	# The pilot was added in the same frame, just before.
	if is_instance_valid(pilot) and pilot.is_inside_tree():
		board(pilot)


func can_use(_character: BFCharacter) -> bool:
	return false


func _physics_process(unscaled_delta: float) -> void:
	if level != null and is_instance_valid(pilot) and pilot.riding == self and not is_wrecked:
		_steer(BF.api.time.scaled_delta(&"enemies", unscaled_delta))
	super(unscaled_delta)


func _steer(delta: float) -> void:
	pilot.intent.clear()
	var hero: BFCharacter = level.get_nearest_character(body.global_position, sight)
	if hero == null:
		if body.global_position.distance_to(home.origin) > 4.0:
			pilot.intent.move = ((home.origin - body.global_position) * Vector3(1.0, 0.0, 1.0)).normalized() * 0.6
		return
	var offset: Vector3 = hero.global_position - body.global_position
	var flat: Vector3 = offset * Vector3(1.0, 0.0, 1.0)
	# Drives past the hero instead of standing still.
	pilot.intent.move = (flat if flat.length() > keep_distance else flat.rotated(Vector3.UP, 1.3)).normalized()
	if def.can_fly():
		pilot.intent.climb = clampf((offset.y + 2.0) * 0.3, -1.0, 1.0)
	_burst -= delta
	if _burst < -2.0:
		_burst = 1.0
	if _burst > 0.0 and heading.angle_to(flat.normalized()) < 0.6:
		pilot.intent.set_held(&"attack", true)


func wreck() -> void:
	if is_wrecked:
		return
	var place: Vector3 = body.global_position
	super()
	if BFStudField.current != null:
		BFStudField.current.drop(place + Vector3.UP, studs)
	if is_instance_valid(pilot):
		BF.api.events.emit(&"enemy_defeated", {&"enemy": pilot, &"id": enemy, &"loot": {}, &"position": place})
		riders.clear()
		driver = null
		pilot.queue_free()
	send(&"all_defeated")
	queue_free()


func _exit_tree() -> void:
	super()
	if is_instance_valid(pilot) and not pilot.is_queued_for_deletion():
		pilot.queue_free()


func get_logic_events() -> Array[StringName]:
	return [&"destroyed", &"all_defeated"]


func describe_for_solver(info: BFSolveInfo) -> void:
	info.events = [&"destroyed", &"all_defeated"]
	info.disappears = true
	info.reach = 6.0
	info.studs = studs
