@tool
class_name BFVfx
extends Node3D
## Visual effects service. Replace it to restyle every effect.

## Bricks in flight at the same time. The oldest is reused when the pool is empty.
const MAX_BURST_BRICKS: int = 160
const BURST_SECONDS: float = 1.6

var _bricks: Array[RigidBody3D] = []
var _brick_ends: PackedFloat32Array = PackedFloat32Array()
var _next_brick: int = 0
var _clock: float = 0.0


static func get_default() -> BFVfx:
	return BF.service(&"vfx") as BFVfx


func _physics_process(delta: float) -> void:
	_clock += delta
	for index: int in _bricks.size():
		var brick: RigidBody3D = _bricks[index]
		if not brick.visible:
			continue
		var left: float = _brick_ends[index] - _clock
		if left <= 0.0:
			_park(brick)
		elif left < 0.4:
			(brick.get_child(0) as Node3D).scale = Vector3.ONE * (left / 0.4)


## Loose bricks fly in all directions.
func brick_burst(origin: Vector3, colors: Array[Color], amount: int = 12, force: float = 4.5) -> void:
	if colors.is_empty():
		return
	for index: int in amount:
		var brick: RigidBody3D = _take_brick()
		var mesh: MeshInstance3D = brick.get_child(0)
		mesh.material_override = BFShape.material(colors[index % colors.size()])
		mesh.scale = Vector3.ONE
		brick.freeze = false
		brick.global_position = origin + Vector3(randf_range(-0.3, 0.3), randf_range(0.0, 0.5), randf_range(-0.3, 0.3))
		brick.linear_velocity = Vector3(randf_range(-1.0, 1.0), randf_range(0.6, 1.6), randf_range(-1.0, 1.0)) * force
		brick.angular_velocity = Vector3(randf(), randf(), randf()) * 12.0


## The real bricks of a prop come apart. Styles: "fly" in all directions, "chunks" in a few pieces, "collapse" straight down.
func prop_burst(prop: BFPropData, place: Transform3D, style: String = "fly") -> void:
	var bricks: BFBrickSet = prop.bricks
	var box: AABB = bricks.get_aabb()
	var center: Vector3 = place * box.get_center()
	var pieces: Array[PackedInt32Array] = []
	if style == "chunks":
		var cells: Dictionary[Vector3i, PackedInt32Array] = {}
		for index: int in bricks.size():
			var cell: Vector3i = Vector3i(((bricks.get_brick_aabb(index).get_center() - box.position) / (box.size.max(Vector3.ONE * 0.1) * 0.51)).floor())
			var list: PackedInt32Array = cells.get(cell, PackedInt32Array())
			list.append(index)
			cells[cell] = list
		pieces.assign(cells.values())
	else:
		# Large props show a part of their bricks.
		var step: int = maxi(ceili(bricks.size() / 60.0), 1)
		for index: int in range(0, bricks.size(), step):
			pieces.append(PackedInt32Array([index]))
	for piece: PackedInt32Array in pieces:
		var middle: Vector3 = bricks.get_brick_aabb(piece[0]).get_center()
		var node: Node3D = Node3D.new()
		add_child(node)
		node.global_transform = place * Transform3D(Basis.IDENTITY, middle)
		var view: Node3D = BFBrickBaker.make_node(bricks, piece, false)
		view.position = -middle
		node.add_child(view)
		var away: Vector3 = (node.global_position - center).normalized() if style != "collapse" else Vector3.ZERO
		var velocity: Vector3 = away * randf_range(2.0, 4.5) + Vector3.UP * (randf_range(2.5, 6.0) if style != "collapse" else 0.0)
		_throw(node, velocity, Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * (7.0 if style != "collapse" else 1.5), place.origin.y)


## Simple flight with one bounce on the ground, without physics bodies.
func _throw(node: Node3D, velocity: Vector3, spin: Vector3, ground: float) -> void:
	var start: Transform3D = node.global_transform
	var fall: float = 14.0
	var height: float = maxf(start.origin.y - ground, 0.0)
	var landing: float = (velocity.y + sqrt(velocity.y * velocity.y + 2.0 * fall * height)) / fall
	var tween: Tween = node.create_tween()
	tween.tween_method(func(time: float) -> void:
		var in_air: float = minf(time, landing)
		node.global_position = start.origin + velocity * in_air + Vector3.DOWN * fall * 0.5 * in_air * in_air
		if time > landing:
			var hop: float = minf((time - landing) / 0.35, 1.0)
			node.global_position += Vector3(velocity.x, 0.0, velocity.z) * hop * 0.12 + Vector3.UP * sin(hop * PI) * 0.18
		node.basis = Basis(spin.normalized(), spin.length() * minf(time, landing + 0.35)) * start.basis,
		0.0, BURST_SECONDS, BURST_SECONDS)
	tween.tween_property(node, ^"scale", Vector3.ONE * 0.01, 0.3)
	tween.tween_callback(node.queue_free)


func sparkle(origin: Vector3, color: Color, amount: int = 14) -> void:
	_particles(origin, color, amount, 2.6, 0.45, 0.05)


func explosion(origin: Vector3, radius: float) -> void:
	_particles(origin, Color(1.0, 0.55, 0.1), 40, radius * 3.0, 0.5, 0.16)
	_particles(origin, Color(0.35, 0.35, 0.38), 20, radius * 1.5, 0.9, 0.22)
	ring(origin, Color(1.0, 0.8, 0.3), radius)


## Flat ring that grows on the ground.
func ring(origin: Vector3, color: Color, radius: float, seconds: float = 0.35) -> void:
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 0.9
	torus.outer_radius = 1.0
	var node: MeshInstance3D = BFShape.mesh(torus, color, Vector3.ZERO, true)
	add_child(node)
	node.global_position = origin + Vector3.UP * 0.1
	node.scale = Vector3.ONE * 0.1
	var tween: Tween = node.create_tween()
	tween.tween_property(node, ^"scale", Vector3(radius, 1.0, radius), seconds)
	tween.tween_callback(node.queue_free)


func beam(from: Vector3, to: Vector3, color: Color, seconds: float = 0.08, width: float = 0.06) -> void:
	var length: float = from.distance_to(to)
	if length < 0.01:
		return
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(width, width, length)
	var node: MeshInstance3D = BFShape.mesh(box, color, Vector3.ZERO, true)
	add_child(node)
	node.global_transform = Transform3D(BFCameraMode.look(from, to).basis, (from + to) * 0.5)
	_free_after(node, seconds)


func clear() -> void:
	for brick: RigidBody3D in _bricks:
		_park(brick)
	for child: Node in get_children():
		if child is not RigidBody3D:
			child.queue_free()


func _particles(origin: Vector3, color: Color, amount: int, speed: float, seconds: float, size: float) -> void:
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3.ONE * size
	box.material = BFShape.material(color, true)
	var particles: CPUParticles3D = CPUParticles3D.new()
	particles.mesh = box
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.amount = amount
	particles.lifetime = seconds
	particles.direction = Vector3.UP
	particles.spread = 180.0
	particles.initial_velocity_min = speed * 0.4
	particles.initial_velocity_max = speed
	particles.gravity = Vector3.DOWN * 4.0
	add_child(particles)
	particles.global_position = origin
	particles.emitting = true
	_free_after(particles, seconds + 0.1)


func _free_after(node: Node, seconds: float) -> void:
	var tween: Tween = node.create_tween()
	tween.tween_interval(seconds)
	tween.tween_callback(node.queue_free)


func _take_brick() -> RigidBody3D:
	if _bricks.size() < MAX_BURST_BRICKS:
		_bricks.append(_new_brick())
		_brick_ends.append(0.0)
		_next_brick = _bricks.size() - 1
	else:
		_next_brick = (_next_brick + 1) % MAX_BURST_BRICKS
	var brick: RigidBody3D = _bricks[_next_brick]
	_brick_ends[_next_brick] = _clock + BURST_SECONDS
	brick.visible = true
	brick.process_mode = Node.PROCESS_MODE_INHERIT
	return brick


func _new_brick() -> RigidBody3D:
	var brick: RigidBody3D = RigidBody3D.new()
	brick.collision_layer = 0
	brick.collision_mask = BF.LAYER_WORLD
	var size: Vector3 = Vector3(0.36, 0.2, 0.22)
	var box: BoxMesh = BoxMesh.new()
	box.size = size
	brick.add_child(BFShape.mesh(box, Color.WHITE))
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	var collision: CollisionShape3D = CollisionShape3D.new()
	collision.shape = shape
	brick.add_child(collision)
	add_child(brick)
	return brick


func _park(brick: RigidBody3D) -> void:
	brick.freeze = true
	brick.visible = false
	brick.process_mode = Node.PROCESS_MODE_DISABLED
