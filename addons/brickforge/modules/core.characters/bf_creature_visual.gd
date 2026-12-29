@tool
class_name BFCreatureVisual
extends BFCharacterVisual
## Four-legged animal made of bricks. Colors come from the appearance.
## skin: head, torso: body, legs: legs, accent: belly and details.

var body: Node3D = Node3D.new()
var head: Node3D = Node3D.new()
var tail: Node3D = Node3D.new()
var saddle: Node3D = Node3D.new()
var legs: Array[Node3D] = []

var _clock: float = randf() * 10.0
var _stride: float = 0.0


func build(def: BFCharacterDef, look: BFFigureAppearance) -> void:
	add_child(body)
	body.position.y = 0.75
	_brick(body, Vector3(0.8, 0.56, 1.6), Vector3(0.0, 0.0, 0.0), look.torso, true)
	_brick(body, Vector3(0.72, 0.16, 1.4), Vector3(0.0, -0.12, 0.0), look.accent, false)
	head.position = Vector3(0.0, 0.55, 0.85)
	body.add_child(head)
	_brick(head, Vector3(0.6, 0.5, 0.6), Vector3(0.0, 0.0, 0.05), look.skin, true)
	_brick(head, Vector3(0.44, 0.24, 0.4), Vector3(0.0, 0.0, 0.5), look.skin, false)
	for side: float in [-1.0, 1.0]:
		_brick(head, Vector3(0.12, 0.24, 0.12), Vector3(0.22 * side, 0.5, -0.1), look.hair, false)
		head.add_child(BFShape.mesh(_eye(), Color.BLACK, Vector3(0.2 * side, 0.34, 0.36)))
	tail.position = Vector3(0.0, 0.5, -0.8)
	body.add_child(tail)
	_brick(tail, Vector3(0.16, 0.16, 0.7), Vector3(0.0, -0.08, -0.3), look.hair, false)
	saddle.position = Vector3(0.0, 0.6, 0.0)
	body.add_child(saddle)
	for index: int in 4:
		var leg: Node3D = Node3D.new()
		@warning_ignore("integer_division")
		leg.position = Vector3(0.28 if index % 2 == 0 else -0.28, 0.05, 0.58 if index / 2 == 0 else -0.58)
		body.add_child(leg)
		_brick(leg, Vector3(0.24, 0.8, 0.24), Vector3(0.0, -0.8, 0.0), look.legs, false)
		legs.append(leg)
	scale = Vector3.ONE * look.scale * (def.height / 1.6)


static func _eye() -> SphereMesh:
	var mesh: SphereMesh = SphereMesh.new()
	mesh.radius = 0.06
	mesh.height = 0.12
	return mesh


func _brick(parent: Node3D, size: Vector3, place: Vector3, color: Color, studs: bool) -> void:
	var node: Node3D = BFShape.brick(size, color, studs)
	node.position = place
	parent.add_child(node)


func get_socket(socket: StringName) -> Node3D:
	return head if socket == &"head" else saddle


func update_pose(character: BFCharacter, delta: float) -> void:
	advance(delta)
	var strike: float = sin(get_action_progress() * PI) if not action.is_empty() else 0.0
	animate(Vector2(character.velocity.x, character.velocity.z).length(), character.is_grounded(), delta, strike)
	body.visible = character.invulnerable_time <= 0.0 or fmod(_clock, 0.2) < 0.12 or character.team != &"hero"


## Moves legs, head and tail. Also used by mounts, which have no character.
func animate(speed: float, is_grounded: bool, delta: float, strike: float = 0.0) -> void:
	_clock += delta
	_stride += speed * delta * 2.4
	var swing: float = minf(speed / 4.0, 1.0) * 0.7
	for index: int in legs.size():
		# Diagonal legs move together, like a trot.
		var phase: float = 0.0 if index in [0, 3] else PI
		var angle: float = sin(_stride + phase) * swing if is_grounded else 0.6 * (1.0 if index < 2 else -1.0)
		legs[index].rotation.x = lerp_angle(legs[index].rotation.x, angle, minf(15.0 * delta, 1.0))
	body.position.y = 0.75 + absf(sin(_stride)) * 0.05 * swing
	head.rotation.x = sin(_clock * 1.7) * 0.06 + strike * 0.7
	body.position.z = strike * 0.3
	tail.rotation = Vector3(0.5, sin(_clock * 5.0) * 0.4, 0.0)


func get_face_box() -> AABB:
	return head.global_transform * AABB(Vector3(-0.3, 0.0, -0.25), Vector3(0.6, 0.5, 0.95))
