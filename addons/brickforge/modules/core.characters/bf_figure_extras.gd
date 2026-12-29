@tool
class_name BFFigureExtras
extends RefCounted
## Wings and tails of figures, made of flat plates with rounded ends.


## Two joints at the back: right and left wing.
static func make_wings(style: String, color: Color) -> Array[Node3D]:
	var result: Array[Node3D] = []
	if style == "none" or style.is_empty():
		return result
	for side: float in [-1.0, 1.0]:
		var wing: Node3D = Node3D.new()
		wing.position.x = 0.08 * side
		match style:
			"feathers":
				for index: int in 6:
					_blade(wing, Vector2(0.14, 0.95 - index * 0.11), side * (0.55 + index * 0.22), color.darkened(index * 0.035), index * 0.012)
			"bat":
				for index: int in 4:
					_blade(wing, Vector2(0.05, 0.95 - index * 0.12), side * (0.5 + index * 0.42), color.darkened(0.3), 0.02)
					if index < 3:
						_blade(wing, Vector2(0.34, 0.74 - index * 0.1), side * (0.71 + index * 0.42), color, 0.0)
			"insect":
				for index: int in 2:
					var clear_color: Color = Color(color, 0.55)
					_blade(wing, Vector2(0.3, 0.95 - index * 0.25), side * (0.75 + index * 0.75), clear_color, index * 0.01)
			"machine":
				for index: int in 3:
					_box(wing, Vector3(0.9 - index * 0.2, 0.12, 0.05), Vector3((0.45 - index * 0.1) * side, 0.12 - index * 0.17, 0.0), color.darkened(index * 0.12))
				_box(wing, Vector3(0.12, 0.42, 0.09), Vector3(0.1 * side, -0.05, 0.0), Color(0.2, 0.22, 0.25))
		result.append(wing)
	return result


static func make_tail(style: String, color: Color) -> Node3D:
	if style == "none" or style.is_empty():
		return null
	var tail: Node3D = Node3D.new()
	var count: int = 7
	for index: int in count:
		var part: float = index / float(count - 1)
		var radius: float = {"lizard": lerpf(0.13, 0.03, part), "fluffy": 0.05 + sin(part * PI) * 0.13}.get(style, 0.04)
		# The tail hangs down first and then curls up.
		var place: Vector3 = Vector3(0.0, -0.32 * sin(part * PI * 0.8), -0.08 - 0.75 * part)
		if style == "cat" or style == "devil":
			place.y += part * part * 0.45
		var ball: SphereMesh = SphereMesh.new()
		ball.radius = radius
		ball.height = maxf(radius * 2.0, 0.2)
		ball.radial_segments = 10
		ball.rings = 5
		var node: MeshInstance3D = BFShape.mesh(ball, color, place)
		node.rotation.x = PI * 0.5
		tail.add_child(node)
	if style == "devil":
		var tip: PrismMesh = PrismMesh.new()
		tip.size = Vector3(0.24, 0.2, 0.05)
		tail.add_child(BFShape.mesh(tip, color, Vector3(0.0, 0.32, -0.86)))
	return tail


static func _blade(parent: Node3D, size: Vector2, angle: float, color: Color, depth: float) -> void:
	var shape: CapsuleMesh = CapsuleMesh.new()
	shape.radius = size.x * 0.5
	shape.height = size.y
	shape.radial_segments = 10
	shape.rings = 3
	var node: MeshInstance3D = BFShape.mesh(shape, color)
	var direction: Vector3 = Vector3(sin(angle), cos(angle), 0.0)
	node.basis = Basis(Vector3.BACK, -angle) * Basis.from_scale(Vector3(1.0, 1.0, 0.25))
	node.position = direction * size.y * 0.45 + Vector3(0.0, 0.0, -depth)
	parent.add_child(node)


static func _box(parent: Node3D, size: Vector3, place: Vector3, color: Color) -> void:
	var box: BoxMesh = BoxMesh.new()
	box.size = size
	parent.add_child(BFShape.mesh(box, color, place))
