@tool
class_name ExampleBossGear
extends BFLevelObject
## A spinning gear that protects the boss. Freeze it, with Time Freeze or with ice.

signal stopped(gear: ExampleBossGear)

## Changed by the module example.time_freeze.
@export var time_group: StringName = &"example.clockwork_boss.gears"
@export var color: Color = Color("d08a2a")

var is_stopped: bool = false

var _wheel: Node3D = Node3D.new()


func _ready() -> void:
	add_child(BFShape.brick(Vector3(0.8, 0.96, 0.8), Color("3a3d46")))
	_wheel.position.y = 1.9
	add_child(_wheel)
	var disc: MeshInstance3D = BFShape.cylinder(0.7, 0.24, color)
	disc.rotation.x = PI * 0.5
	disc.position = Vector3.ZERO
	_wheel.add_child(disc)
	for index: int in 8:
		var tooth: BoxMesh = BoxMesh.new()
		tooth.size = Vector3(0.28, 0.4, 0.24)
		var arm: Node3D = Node3D.new()
		arm.rotation.z = TAU * index / 8.0
		arm.add_child(BFShape.mesh(tooth, color, Vector3(0.0, 0.8, 0.0)))
		_wheel.add_child(arm)
	add_child(BFShape.body(Vector3(0.8, 2.6, 0.8), BF.LAYER_OBJECTS))
	var box: BFHurtbox = BFHurtbox.attach(self, Vector3(1.6, 2.6, 0.8), _on_hit)
	box.team = &"enemy"
	box.filter = func(tags: Array[StringName]) -> bool: return &"ice" in tags


func _process(delta: float) -> void:
	if is_stopped:
		return
	_wheel.rotation.z += delta * 4.0
	if level != null and time_group == ExampleFreezeField.GROUP:
		stop()


func _on_hit(hit: BFHit) -> void:
	if &"ice" in hit.tags:
		stop()


func stop() -> void:
	if is_stopped:
		return
	is_stopped = true
	for child: Node in _wheel.find_children("*", "MeshInstance3D", true, false):
		(child as MeshInstance3D).material_override = BFShape.material(Color("9fe8ff"))
	BFVfx.get_default().sparkle(global_position + Vector3.UP * 2.0, Color("9fe8ff"), 20)
	BFAudio.get_default().play_at(&"hit", global_position, 0.6)
	send(&"stopped")
	stopped.emit(self)


func get_logic_events() -> Array[StringName]:
	return [&"stopped"]


func get_logic_actions() -> Array[StringName]:
	var actions: Array[StringName] = super()
	actions.append(&"stop")
	return actions


func run_action(action: StringName, argument: Variant = null) -> void:
	if action == &"stop":
		stop()
	else:
		super(action, argument)
