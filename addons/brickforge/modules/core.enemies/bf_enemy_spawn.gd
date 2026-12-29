@tool
class_name BFEnemySpawn
extends BFLevelObject
## Place where enemies appear.

@export var enemy: StringName = &""
@export_range(1, 20) var count: int = 1
@export_range(0.0, 20.0, 0.1) var spread: float = 1.5
## Start: at once. Near: when a hero comes close. Logic: when the action "spawn" runs.
@export_enum("start", "near", "logic") var appears: String = "start"
@export_range(1.0, 60.0, 0.5) var near_distance: float = 9.0
## New enemies come until all waves are defeated.
@export_range(1, 20) var waves: int = 1
@export_range(0.0, 60.0, 0.5) var wave_pause: float = 1.5
## They come back this many seconds after all are defeated. 0 never.
@export_range(0.0, 600.0, 1.0) var respawn_seconds: float = 0.0
## Points relative to this place.
@export var patrol: PackedVector3Array = PackedVector3Array()

var living: Array[BFEnemyBrain] = []
var defeated: int = 0

var _wave: int = 0
var _is_running: bool = false


func _ready() -> void:
	if level == null or Engine.is_editor_hint():
		_show_preview()
	elif appears == "start":
		spawn_wave.call_deferred()


func get_def() -> BFEnemyDef:
	return BF.api.content.get_item(&"enemies", enemy) as BFEnemyDef


func _show_preview() -> void:
	var def: BFEnemyDef = get_def()
	var figure: BFCharacterDef = def.figure if def != null else BFCharacterDef.new()
	for index: int in mini(count, 6):
		var script: GDScript = BF.api.registry.get_entry(&"body_types", figure.body_type)
		var visual: BFCharacterVisual = (script if script != null else BFMinifigVisual).new()
		visual.build(figure, figure.appearance)
		visual.position = _get_offset(index)
		add_child(visual)


func _get_offset(index: int) -> Vector3:
	if count == 1:
		return Vector3.ZERO
	var angle: float = TAU * index / count
	return Vector3(sin(angle), 0.0, cos(angle)) * spread


func _physics_process(_delta: float) -> void:
	if level == null or _is_running or not is_enabled or appears != "near" or Engine.is_editor_hint():
		return
	if level.get_nearest_character(global_position, near_distance) != null:
		spawn_wave()


func spawn_wave() -> void:
	var def: BFEnemyDef = get_def()
	if def == null:
		BFLog.warn(&"enemies", "'%s': unknown enemy '%s'." % [object_name, enemy])
		return
	if not is_inside_tree() or not is_enabled:
		return
	_is_running = true
	_wave += 1
	for index: int in count:
		var brain: BFEnemyBrain = BFEnemyBrain.create(def)
		for meta: StringName in get_meta_list():
			brain.character.set_meta(meta, get_meta(meta))
		for point: Vector3 in patrol:
			brain.patrol.append(global_transform * point)
		var place: Vector3 = global_transform * _get_offset(index)
		brain.enter(level, place + Vector3.UP * 0.05, global_basis.z.normalized())
		brain.defeated.connect(_on_defeated)
		living.append(brain)
		if appears != "start" or _wave > 1:
			BFVfx.get_default().sparkle(place + Vector3.UP, Color("ff6040"), 10)
	send(&"spawned")


func _on_defeated(brain: BFEnemyBrain) -> void:
	living.erase(brain)
	defeated += 1
	send(&"enemy_defeated")
	if not living.is_empty():
		return
	if _wave < waves:
		get_tree().create_timer(wave_pause, false, true).timeout.connect(spawn_wave)
		return
	send(&"all_defeated")
	if respawn_seconds > 0.0:
		_wave = 0
		get_tree().create_timer(respawn_seconds, false, true).timeout.connect(func() -> void:
			if appears == "near":
				_is_running = false
			else:
				spawn_wave())


func get_logic_events() -> Array[StringName]:
	return [&"spawned", &"enemy_defeated", &"all_defeated"]


func get_logic_actions() -> Array[StringName]:
	var actions: Array[StringName] = super()
	actions.append_array([&"spawn", &"defeat_all"])
	return actions


func run_action(action: StringName, argument: Variant = null) -> void:
	match action:
		&"spawn":
			spawn_wave()
		&"defeat_all":
			for brain: BFEnemyBrain in living.duplicate():
				brain.character.defeat()
		_:
			super(action, argument)


func describe_for_solver(info: BFSolveInfo) -> void:
	info.events = [&"spawned", &"enemy_defeated", &"all_defeated"]
	info.reach = 4.0
	var def: BFEnemyDef = get_def()
	if def != null:
		info.studs = def.studs * count * waves


func _on_unload() -> void:
	for brain: BFEnemyBrain in living:
		if is_instance_valid(brain) and is_instance_valid(brain.character):
			brain.character.queue_free()
	living.clear()
