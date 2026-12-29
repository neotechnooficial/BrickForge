@tool
class_name ExampleClockGate
extends BFBlock
## A gate driven by a fast clock. It opens only while its time stands still.

@export var stays_open: bool = false

var _hands: Array[Node3D] = []


func _init() -> void:
	size = Vector3(3.2, 2.88, 0.48)
	color = Color("c98a3d")
	move_offset = Vector3(0.0, -2.96, 0.0)
	move_seconds = 0.5
	time_group = &"example.time_freeze.gates"


func _ready() -> void:
	super()
	for side: float in [-1.0, 1.0] as Array[float]:
		var face: MeshInstance3D = BFShape.cylinder(minf(size.x, size.y) * 0.32, 0.08, Color("f4efe0"))
		face.rotation.x = PI * 0.5
		face.position = Vector3(0.0, size.y * 0.5, side * (size.z * 0.5 + 0.04))
		_body.add_child(face)
		for index: int in 2:
			var hand: Node3D = Node3D.new()
			hand.position = face.position + Vector3(0.0, 0.0, side * 0.06)
			var box: BoxMesh = BoxMesh.new()
			var length: float = size.y * (0.26 if index == 0 else 0.18)
			box.size = Vector3(0.08, length, 0.05)
			hand.add_child(BFShape.mesh(box, Color("2a2c33"), Vector3(0.0, length * 0.5, 0.0)))
			_body.add_child(hand)
			_hands.append(hand)


func is_frozen() -> bool:
	return time_group == ExampleFreezeField.GROUP


func _process(delta: float) -> void:
	if is_frozen() or (stays_open and is_open):
		return
	for index: int in _hands.size():
		_hands[index].rotation.z -= delta * (6.0 if index % 2 == 0 else 1.5)


func _physics_process(delta: float) -> void:
	super(delta)
	if level == null or not is_enabled:
		return
	if is_frozen():
		open()
	elif is_open and not stays_open:
		close()


func describe_for_solver(info: BFSolveInfo) -> void:
	super(info)
	info.required = BFSolveInfo.tag(&"time_freeze")
	info.reach = 5.0
	info.opens = [info.name]
	info.events = [&"opened"]
