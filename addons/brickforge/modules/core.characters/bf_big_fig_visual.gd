@tool
class_name BFBigFigVisual
extends BFMinifigVisual
## Large, heavy figure with long arms. Original design made of simple shapes.


func _make_joints() -> void:
	super()
	hip_height = 0.72
	body.position.y = hip_height
	head.position = Vector3(0.0, 0.98, 0.12)
	right_arm.position = Vector3(-0.72, 0.8, 0.0)
	left_arm.position = Vector3(0.72, 0.8, 0.0)
	right_leg.position = Vector3(-0.3, 0.0, 0.0)
	left_leg.position = Vector3(0.3, 0.0, 0.0)
	right_hand.position = Vector3(-0.08, -1.05, 0.12)
	left_hand.position = Vector3(0.08, -1.05, 0.12)
	back.position = Vector3(0.0, 0.7, -0.45)


func _make_parts(look: BFFigureAppearance) -> void:
	var chest: MeshInstance3D = _round(torso, 0.62, 1.15, Vector3(0.0, 0.5, 0.0), look.torso, Vector3(1.15, 1.0, 0.78))
	add_paint_part(&"torso", torso, [chest], look, look.torso, {}, {&"front": Rect2(-0.38, 0.87, 0.76, 0.7), &"back": Rect2(-0.38, 0.87, 0.76, 0.7)} as Dictionary[StringName, Rect2], 0.0, "big_torso")
	var belly: MeshInstance3D = _round(torso, 0.4, 0.8, Vector3(0.0, 0.05, 0.02), look.hips, Vector3(1.1, 0.7, 0.9))
	add_paint_part(&"hips", torso, [belly], look, look.hips, {}, {}, 0.0, "big_hips")
	var skull: MeshInstance3D = _round(head, 0.27, 0.54, Vector3(0.0, 0.2, 0.05), look.skin, Vector3(1.05, 1.0, 1.0))
	add_paint_part(&"head", head, [skull], look, look.skin, {}, {&"around": Rect2(0.05, 0.4, 0.51, 0.4)} as Dictionary[StringName, Rect2], BFFigurePrints.FACE_ARC, "big_head")
	for eye: float in [-0.1, 0.1]:
		_box(head, Vector3(0.07, 0.07, 0.04), Vector3(eye, 0.25, 0.31), Color.BLACK)
	_box(head, Vector3(0.38, 0.06, 0.1), Vector3(0.0, 0.34, 0.27), look.hair)
	_box(head, Vector3(0.22, 0.05, 0.04), Vector3(0.0, 0.1, 0.31), Color(0.12, 0.08, 0.08))
	for side: Array in [[right_arm, right_hand, -1.0], [left_arm, left_hand, 1.0]]:
		var arm: Node3D = side[0]
		var sign_x: float = side[2]
		var name_of_side: String = "right" if sign_x < 0.0 else "left"
		var upper: MeshInstance3D = _round(arm, 0.27, 0.62, Vector3(0.04 * sign_x, -0.18, 0.0), look.arms)
		var lower: MeshInstance3D = _round(arm, 0.22, 0.6, Vector3(0.08 * sign_x, -0.66, 0.06), look.arms)
		add_paint_part(StringName(name_of_side + "_arm"), arm, [upper], look, look.arms, {}, {}, 0.0, "big_arm" + name_of_side)
		add_paint_part(StringName(name_of_side + "_forearm"), arm, [lower], look, look.arms, {}, {}, 0.0, "big_forearm" + name_of_side)
		var hand: Node3D = side[1]
		add_paint_part(StringName(name_of_side + "_hand"), hand, [_round(hand, 0.25, 0.5, Vector3.ZERO, look.hands)], look, look.hands, {}, {}, 0.0, "big_hand")
	for leg: Node3D in [right_leg, left_leg]:
		var thigh: MeshInstance3D = _round(leg, 0.26, 0.62, Vector3(0.0, -0.3, 0.0), look.legs)
		add_paint_part(&"right_leg" if leg == right_leg else &"left_leg", leg, [thigh], look, look.legs, {}, {}, 0.0, "big_leg")
		_box(leg, Vector3(0.46, 0.16, 0.62), Vector3(0.0, -0.64, 0.08), look.legs.darkened(0.2))
	# Studs on the shoulders show that this is a brick figure.
	for stud: Vector3 in [Vector3(-0.42, 1.0, 0.0), Vector3(0.42, 1.0, 0.0)]:
		torso.add_child(BFShape.mesh(BFShape._stud_mesh(), look.accent, stud))
	if not look.headgear.is_empty():
		_part(head, look.headgear, look.get_headgear_color(), Vector3(0.0, 0.5, 0.05))


func _round(parent: Node3D, radius: float, height: float, place: Vector3, color: Color, stretch: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var shape: CapsuleMesh = CapsuleMesh.new()
	shape.radius = radius
	shape.height = maxf(height, radius * 2.0)
	shape.radial_segments = 20
	shape.rings = 5
	var node: MeshInstance3D = BFShape.mesh(shape, color, place)
	node.scale = stretch
	parent.add_child(node)
	return node


func get_face_box() -> AABB:
	return head.global_transform * AABB(Vector3(-0.28, -0.07, -0.22), Vector3(0.56, 0.54, 0.54))
