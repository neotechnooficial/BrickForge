@tool
class_name BFRace
extends BFInteractable
## Starts a race through gates. Works on foot and with vehicles.

@export var title: String = "Race"
## Gates in the right order.
@export var checkpoints: Array[StringName] = []
@export_range(1, 10) var laps: int = 1
@export_range(5.0, 900.0, 1.0) var time_limit: float = 60.0
@export var needs_vehicle: bool = false
## Rival that drives the same way. It has no collision.
@export var vehicle: StringName = &""
@export_range(1.0, 60.0, 0.5) var rival_speed: float = 10.0
@export var studs: int = 3000
@export var gives_gold_brick: bool = true

static var current: BFRace

var gate: int = 0
var time_left: float = 0.0
var racer: BFPlayer

var _countdown: float = 0.0
var _rival: BFVehicleVisual
var _rival_gate: int = 0


func _ready() -> void:
	add_child(BFShape.cylinder(1.3, 0.1, Color("ffb400"), true))
	add_child(BFShape.label(title, 2.4))


func _exit_tree() -> void:
	if current == self:
		current = null


func get_gate_count() -> int:
	return checkpoints.size() * laps


func can_use(character: BFCharacter) -> bool:
	return current == null and character.get_player() != null and super(character)


func _on_begin(character: BFCharacter) -> void:
	character.stop_using()
	start(character.get_player())


func start(player: BFPlayer) -> void:
	if current != null or checkpoints.is_empty():
		return
	for id: StringName in checkpoints:
		if level.find_object(id) is not BFRaceGate:
			BFLog.warn(&"world", "The race '%s' needs a gate named '%s'." % [object_name, id])
			return
	current = self
	racer = player
	gate = 0
	time_left = time_limit
	_countdown = 3.0
	_show_gates()
	if BF.api.content.has_item(&"vehicles", vehicle):
		_rival = BFVehicleVisual.create(BF.api.content.get_item(&"vehicles", vehicle) as BFVehicleDef)
		level.add_effect(_rival)
		_rival.global_position = global_position + global_basis.x * 2.5
		_rival_gate = 0
	BFHud.show_message(tr("Get ready!"), 2.5)
	send(&"started", {&"character": player.active_character})


func _get_gate(index: int) -> BFRaceGate:
	return level.find_object(checkpoints[index % checkpoints.size()]) as BFRaceGate if index < get_gate_count() else null


func _show_gates() -> void:
	for id: StringName in checkpoints:
		var item: BFRaceGate = level.find_object(id) as BFRaceGate
		if item != null:
			item.set_next(false)
	if _get_gate(gate + 1) != null:
		_get_gate(gate + 1).set_next(false, true)
	if _get_gate(gate) != null:
		_get_gate(gate).set_next(true)


func _physics_process(delta: float) -> void:
	if current != self or Engine.is_editor_hint():
		return
	if racer == null or not is_instance_valid(racer.active_character):
		_end(false)
		return
	if _countdown > 0.0:
		_countdown -= delta
		if _countdown <= 0.0:
			BFHud.show_message(tr("Go!"), 1.0)
			BFAudio.get_default().play(&"build_done")
		return
	time_left -= delta
	_move_rival(delta)
	var runner: BFCharacter = racer.active_character as BFCharacter
	var is_riding: bool = is_instance_valid(runner.riding)
	var next: BFRaceGate = _get_gate(gate)
	var place: Vector3 = (runner.riding.get(&"body") as Node3D).global_position if is_riding and runner.riding.get(&"body") is Node3D else runner.global_position
	if next != null and next.contains(place + Vector3.UP * 0.8) and (is_riding or not needs_vehicle):
		gate += 1
		BFAudio.get_default().play(&"stud", 1.0 + gate * 0.05)
		BFVfx.get_default().sparkle(next.global_position + Vector3.UP * 2.0, next.color, 16)
		_show_gates()
	if gate >= get_gate_count():
		_end(true)
	elif time_left <= 0.0 or (_rival != null and _rival_gate >= get_gate_count()):
		_end(false)


func _move_rival(delta: float) -> void:
	var next: BFRaceGate = _get_gate(_rival_gate) if _rival != null else null
	if next == null:
		return
	var way: Vector3 = next.global_position - _rival.global_position
	var step: float = rival_speed * delta
	if way.length() <= maxf(step, 0.8):
		_rival_gate += 1
		return
	_rival.global_position += way.normalized() * step
	var flat: Vector3 = way * Vector3(1.0, 0.0, 1.0)
	if flat.length() > 0.01:
		_rival.rotation.y = lerp_angle(_rival.rotation.y, atan2(flat.x, flat.z), minf(delta * 5.0, 1.0))
	_rival.animate(rival_speed, 0.0, 0.0, true, delta)


func _end(has_won: bool) -> void:
	current = null
	for id: StringName in checkpoints:
		var item: BFRaceGate = level.find_object(id) as BFRaceGate
		if item != null:
			item.set_next(false)
	if _rival != null:
		_rival.queue_free()
		_rival = null
	if not has_won:
		BFHud.show_message(tr("So close! Try again."))
		BFAudio.get_default().play(&"denied")
		send(&"lost")
		return
	BFHud.show_message("%s %s" % [tr("You won!"), BFBinding.format(time_limit - time_left, "time")])
	BFAudio.get_default().play(&"fanfare")
	var progress: BFProgress = BF.service(&"progress")
	var key: String = "race:%s:%s" % [BFLevel.current.def.id if BFLevel.current != null else &"", object_name]
	# The prize is paid once, then races are for fun.
	if not BFTravel.get_flags().has(key):
		BFTravel.get_flags()[key] = true
		progress.add_studs(studs)
		if gives_gold_brick:
			progress.add_gold_brick(key)
	BF.api.events.emit(&"race_won", {&"name": object_name, &"seconds": time_limit - time_left})
	send(&"won", {&"character": racer.active_character})


static func read_source(_index: int) -> Variant:
	if not is_instance_valid(current):
		return {"active": false}
	return {"active": true, "gate": current.gate, "gates": current.get_gate_count(), "left": maxf(current.time_left, 0.0)}


func get_map_color() -> Color:
	return Color("ffb400")


func get_logic_events() -> Array[StringName]:
	return [&"started", &"won", &"lost"]


func describe_for_solver(info: BFSolveInfo) -> void:
	info.required = required
	info.reach = radius
	info.events = [&"started", &"won", &"lost"]
