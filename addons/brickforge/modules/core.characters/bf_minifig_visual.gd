@tool
class_name BFMinifigVisual
extends BFCharacterVisual
## Brick figure with swappable parts.

const HIP_HEIGHT: float = 0.8
const LEG_PIVOT: float = 0.56
const SHOULDER: Vector3 = Vector3(0.311, 0.46, 0.0)
const NECK_HEIGHT: float = 0.64
const SHORT_HIP_HEIGHT: float = 0.52
const GRIP: Vector3 = Vector3(0.0, 0.0, 0.2)

var hip_height: float = HIP_HEIGHT
var body: Node3D = Node3D.new()
var torso: Node3D = Node3D.new()
var head: Node3D = Node3D.new()
var right_arm: Node3D = Node3D.new()
var left_arm: Node3D = Node3D.new()
var right_leg: Node3D = Node3D.new()
var left_leg: Node3D = Node3D.new()
var right_hand: Node3D = Node3D.new()
var left_hand: Node3D = Node3D.new()
var back: Node3D = Node3D.new()

var _clock: float = randf() * 10.0
var _stride: float = 0.0
var _idle: float = 0.0
var _is_visible_phase: bool = true
var _look: BFFigureAppearance
var _style: BFAnimationStyle
var _fidgets: Array[StringName] = []
var _face: MeshInstance3D
var _mood: String = ""
var _tail: Node3D
var _wings: Array[Node3D] = []


func build(def: BFCharacterDef, look: BFFigureAppearance) -> void:
	_look = look
	_style = BF.api.registry.get_entry(&"animation_styles", def.animation_style) if BF.api != null else null
	_fidgets = def.fidgets
	_make_joints()
	_make_parts(look)
	_make_extras(look)
	scale = Vector3.ONE * look.scale * (def.height / 1.9)


func _make_joints() -> void:
	add_child(body)
	# The body turns around the hips, so flips look right.
	body.position.y = HIP_HEIGHT
	torso.position.y = 0.0
	body.add_child(torso)
	head.position.y = NECK_HEIGHT
	torso.add_child(head)
	# The model looks along +Z, so its right side is -X.
	right_arm.position = Vector3(-SHOULDER.x, SHOULDER.y, 0.0)
	left_arm.position = SHOULDER
	torso.add_child(right_arm)
	torso.add_child(left_arm)
	right_leg.position = Vector3(0.0, LEG_PIVOT - HIP_HEIGHT, 0.0)
	left_leg.position = right_leg.position
	body.add_child(right_leg)
	body.add_child(left_leg)
	right_hand.position = Vector3(-0.1, -0.38, 0.2)
	left_hand.position = Vector3(0.1, -0.38, 0.2)
	right_arm.add_child(right_hand)
	left_arm.add_child(left_hand)
	back.position = Vector3(0.0, 0.5, -0.22)
	torso.add_child(back)


func _make_parts(look: BFFigureAppearance) -> void:
	_paint(&"torso", torso, "973", _part(torso, "973", look.torso, Vector3(0.0, NECK_HEIGHT, 0.0)), look, look.torso, {}, {
		&"front": Rect2(-0.37, 0.63, 0.74, 0.63), &"back": Rect2(-0.37, 0.63, 0.74, 0.63)} as Dictionary[StringName, Rect2])
	# One picture goes over both legs.
	var shared: Dictionary[StringName, String] = {&"front": "legs/front"}
	if look.short_legs:
		body.position.y = SHORT_HIP_HEIGHT
		_paint(&"short_legs", body, "41879a", _part(body, "41879a", look.legs, Vector3.ZERO), look, look.legs, shared, {&"front": Rect2(-0.37, -0.08, 0.74, 0.42)} as Dictionary[StringName, Rect2])
	else:
		_paint(&"hips", body, "3815b", _part(body, "3815b", look.hips, Vector3.ZERO), look, look.hips)
		var frame: Dictionary[StringName, Rect2] = {&"front": Rect2(-0.37, -0.04, 0.74, 0.5)}
		_paint(&"right_leg", right_leg, "3816b", _part(right_leg, "3816b", look.legs, Vector3.ZERO), look, look.legs, shared, frame)
		_paint(&"left_leg", left_leg, "3817b", _part(left_leg, "3817b", look.legs, Vector3.ZERO), look, look.legs, shared, frame)
	hip_height = body.position.y
	for side: Array in [[right_arm, right_hand, -1.0, "3818", "right"], [left_arm, left_hand, 1.0, "3819", "left"]]:
		var tilt: Basis = Basis(Vector3.BACK, deg_to_rad(9.782) * float(side[2]))
		var arm: Node3D = side[0]
		_paint(StringName(str(side[4]) + "_arm"), arm, str(side[3]), _part(arm, str(side[3]), look.arms, Vector3.ZERO, tilt), look, look.arms)
		var hand: Node3D = side[1]
		hand.transform = Transform3D(tilt, Vector3.ZERO) * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(45.0)), Vector3(0.1 * float(side[2]), -0.38, 0.2))
		_paint(StringName(str(side[4]) + "_hand"), hand, "3820", _part(hand, "3820", look.hands, Vector3.ZERO), look, look.hands)
	var skull: MeshInstance3D = _part(head, "3626c", look.skin, Vector3(0.0, 0.48, 0.0))
	var edges: Vector2 = BFFigurePrints.FACE_EDGES
	var face: BFPaintPart = add_paint_part(&"head", head, [skull], look, look.skin, {}, {
		&"around": Rect2(0.0, edges.y, 0.26 * BFFigurePrints.FACE_ARC, edges.y - edges.x)} as Dictionary[StringName, Rect2], BFFigurePrints.FACE_ARC, "3626c")
	_face = face.add_print(&"around", BFFigurePrints.get_face(look.face, look.hair))
	if not look.headgear.is_empty():
		_paint(&"hair", head, look.headgear, _part(head, look.headgear, look.get_headgear_color(), Vector3(0.0, 0.48, 0.0)), look, look.get_headgear_color())
	# The grip is in front of the hand.
	if not look.right_hand.is_empty():
		_part(right_hand, look.right_hand, look.item_color, GRIP)
	if not look.left_hand.is_empty():
		_part(left_hand, look.left_hand, look.item_color, GRIP)
	if not look.back.is_empty():
		_part(torso, look.back, look.accent, Vector3(0.0, NECK_HEIGHT, 0.0))
	if look.cape:
		_part(torso, "4524", look.extra_color, Vector3(0.0, NECK_HEIGHT, 0.0))
	if not look.neck.is_empty():
		_part(torso, look.neck, look.accent, Vector3(0.0, NECK_HEIGHT, 0.0))


func _paint(id: StringName, holder: Node3D, part: String, node: MeshInstance3D, look: BFFigureAppearance, color: Color, keys: Dictionary[StringName, String] = {}, frames: Dictionary[StringName, Rect2] = {}) -> void:
	add_paint_part(id, holder, [node], look, color, keys, frames, 0.0, "%s|%s" % [id, part])


## Wings and tail.
func _make_extras(look: BFFigureAppearance) -> void:
	for wing: Node3D in BFFigureExtras.make_wings(look.wings, look.extra_color):
		back.add_child(wing)
		_wings.append(wing)
	_tail = BFFigureExtras.make_tail(look.tail, look.extra_color)
	if _tail != null:
		_tail.position = Vector3(0.0, 0.02, -0.2)
		torso.add_child(_tail)


## Changes the face: "", "angry", "scared" or "happy".
func set_mood(mood: String) -> void:
	if mood == _mood or _face == null:
		return
	_mood = mood
	(_face.material_override as ShaderMaterial).set_shader_parameter(&"art", BFFigurePrints.get_face(_look.get_face(mood), _look.hair))


func _find_mood(character: BFCharacter) -> String:
	if action in [&"hurt", &"scared"] or character.stun_time > 0.0:
		return "scared"
	if String(action).begins_with("attack") or action in [&"slam", &"shoot"] or character.is_blocking:
		return "angry"
	return "happy" if action in [&"celebrate", &"dance", &"wave"] else ""


func _part(parent: Node3D, id: String, color: Color, place: Vector3, turn: Basis = Basis.IDENTITY) -> MeshInstance3D:
	var node: MeshInstance3D = BFBrickBaker.make_part_node(id, color, Transform3D(turn, place))
	parent.add_child(node)
	return node


func _box(parent: Node3D, size: Vector3, position_in_parent: Vector3, color: Color) -> void:
	var box: BoxMesh = BoxMesh.new()
	box.size = size
	parent.add_child(BFShape.mesh(box, color, position_in_parent))


func get_socket(socket: StringName) -> Node3D:
	match socket:
		&"right_hand":
			return right_hand
		&"left_hand":
			return left_hand
		&"head":
			return head
		&"back":
			return back
	return self


func update_pose(character: BFCharacter, delta: float) -> void:
	advance(delta)
	_clock += delta
	_stride += Vector2(character.velocity.x, character.velocity.z).length() * delta * 2.6 * (_style.speed if _style != null else 1.0)
	_fidget(character, delta)
	var pose: BFFigurePose = BFFigurePose.compute(character, _clock, _stride, action, get_action_progress())
	if _style != null:
		_style.adjust(pose, _stride, minf(Vector2(character.velocity.x, character.velocity.z).length() / 4.0, 1.0), not action.is_empty() or character.mode != BFCharacter.Mode.NORMAL)
	set_mood(_find_mood(character))
	_move_extras(character)
	apply_pose(pose, 1.0 if not action.is_empty() else minf(20.0 * delta, 1.0))
	# Blink while the character cannot be hurt.
	_is_visible_phase = character.invulnerable_time <= 0.0 or fmod(_clock, 0.2) < 0.12 or character.team != &"hero"
	body.visible = _is_visible_phase


func apply_pose(pose: BFFigurePose, weight: float) -> void:
	# In Godot a positive X rotation moves a hanging limb backwards.
	right_arm.rotation.x = lerp_angle(right_arm.rotation.x, -pose.right_arm, weight)
	left_arm.rotation.x = lerp_angle(left_arm.rotation.x, -pose.left_arm, weight)
	right_leg.rotation.x = lerp_angle(right_leg.rotation.x, -pose.right_leg, weight)
	left_leg.rotation.x = lerp_angle(left_leg.rotation.x, -pose.left_leg, weight)
	torso.rotation.x = lerp_angle(torso.rotation.x, pose.torso_lean, weight)
	torso.rotation.y = lerp_angle(torso.rotation.y, pose.torso_twist, weight)
	head.rotation.y = lerp_angle(head.rotation.y, pose.head_yaw, weight)
	head.rotation.x = lerp_angle(head.rotation.x, pose.head_pitch, weight)
	body.rotation.x = lerp_angle(body.rotation.x, pose.body_pitch, weight)
	body.rotation.z = lerp_angle(body.rotation.z, pose.body_roll, weight)
	body.position.y = lerpf(body.position.y, hip_height + pose.lift, weight)


## Small jokes when nothing happens.
func _fidget(character: BFCharacter, delta: float) -> void:
	if character.intent.move.is_zero_approx() and character.busy_with == null and action.is_empty() and character.mode == BFCharacter.Mode.NORMAL:
		_idle += delta
	else:
		_idle = 0.0
	if _idle > 6.0:
		_idle = randf_range(0.0, 3.0)
		if not _fidgets.is_empty():
			play_action(_fidgets.pick_random() as StringName, 1.4)


func _move_extras(character: BFCharacter) -> void:
	var is_airborne: bool = character.mode == BFCharacter.Mode.FLY or not character.is_grounded()
	for index: int in _wings.size():
		var beat: float = sin(_clock * (14.0 if is_airborne else 1.6)) * (0.55 if is_airborne else 0.08)
		_wings[index].rotation.y = (-1.0 if index == 0 else 1.0) * (0.35 + beat)
	if _tail != null:
		_tail.rotation.y = sin(_clock * 2.2) * 0.3


func get_face_box() -> AABB:
	return head.global_transform * AABB(Vector3(-0.26, 0.0, -0.26), Vector3(0.52, 0.48, 0.52))
