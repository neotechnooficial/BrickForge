@tool
class_name BFCharacterVisual
extends Node3D
## Base class of character bodies. Register new ones in the "body_types" category.
## The model looks along +Z in its own space.

var action: StringName
var action_time: float = 0.0
var action_length: float = 1.0

var _yaw: float = 0.0
var _wanted_yaw: float = 0.0


static func create_for(character: BFCharacter) -> BFCharacterVisual:
	var script: GDScript = BF.api.registry.get_entry(&"body_types", character.def.body_type)
	if script == null:
		BFLog.warn(&"characters", "Unknown body type '%s'." % character.def.body_type)
		script = BFMinifigVisual
	var result: BFCharacterVisual = script.new()
	result.build(character.def, character.get_appearance())
	return result


func build(_def: BFCharacterDef, _look: BFFigureAppearance) -> void:
	pass


## Moves the joints. Called every physics frame.
func update_pose(_character: BFCharacter, _delta: float) -> void:
	pass


## A node other systems can attach to: "right_hand", "left_hand", "head" or "back".
func get_socket(_socket: StringName) -> Node3D:
	return self


## The face in global space. Pictures of characters put its middle in their middle.
## Bodies without this function use the bone "head", or the top of the figure.
func get_face_box() -> AABB:
	var whole: AABB = AABB()
	for child: Node in find_children("*", "VisualInstance3D", true, false):
		var node: VisualInstance3D = child as VisualInstance3D
		var box: AABB = node.global_transform * node.get_aabb()
		if node is GeometryInstance3D and box.has_volume():
			whole = whole.merge(box) if whole.has_volume() else box
	var extent: float = maxf(whole.size.y * 0.26, 0.05)
	var middle: Vector3 = Vector3(whole.get_center().x, whole.end.y - extent * 0.5, whole.get_center().z)
	for child: Node in find_children("*", "Skeleton3D", true, false):
		var skeleton: Skeleton3D = child as Skeleton3D
		for bone: int in skeleton.get_bone_count():
			if skeleton.get_bone_name(bone).to_lower().trim_prefix("mixamorig:").trim_prefix("mixamorig_") == "head":
				middle = skeleton.global_transform * skeleton.get_bone_global_rest(bone).origin + Vector3.UP * extent * 0.5
	return AABB(middle - Vector3.ONE * extent * 0.5, Vector3.ONE * extent)


func play_action(animation: StringName, seconds: float) -> void:
	action = animation
	action_time = seconds
	action_length = maxf(seconds, 0.01)


func set_facing(direction: Vector3, immediately: bool = false) -> void:
	_wanted_yaw = atan2(direction.x, direction.z)
	if immediately:
		_yaw = _wanted_yaw
		rotation.y = _yaw


func advance(delta: float) -> void:
	_yaw = lerp_angle(_yaw, _wanted_yaw, minf(18.0 * delta, 1.0))
	rotation.y = _yaw
	action_time = maxf(action_time - delta, 0.0)
	if action_time <= 0.0:
		action = &""


## Progress of the current action from 0 to 1.
func get_action_progress() -> float:
	return 1.0 - action_time / action_length
