@tool
class_name BFAnimationStyle
extends RefCounted
## Changes how a figure moves. Register your own in the "animation_styles" category.

var display_name: String = "Classic"
## Multiplies the swing of arms and legs.
var swing: float = 1.0
var speed: float = 1.0
## Leans the upper body all the time, in radians.
var lean: float = 0.0
## Extra hop while running, in meters.
var bounce: float = 0.0
## Sways from side to side, in radians.
var sway: float = 0.0
## Moves in small steps like a machine. 0 is smooth.
var steps: float = 0.0
## Holds both arms forward, in radians.
var arms_forward: float = 0.0


static func make(title: String, values: Dictionary[StringName, float]) -> BFAnimationStyle:
	var result: BFAnimationStyle = BFAnimationStyle.new()
	result.display_name = title
	for key: StringName in values:
		result.set(key, values[key])
	return result


## Override this for full control. [param is_acting] is true during attacks and other one-time actions.
func adjust(pose: BFFigurePose, stride: float, moving: float, is_acting: bool) -> void:
	pose.torso_lean += lean
	pose.lift += absf(cos(stride)) * bounce * moving
	pose.body_roll += sin(stride) * sway * moving
	if is_acting:
		return
	pose.right_leg *= swing
	pose.left_leg *= swing
	pose.right_arm = pose.right_arm * swing + arms_forward
	pose.left_arm = pose.left_arm * swing + arms_forward
	if steps > 0.0:
		for joint: StringName in [&"right_arm", &"left_arm", &"right_leg", &"left_leg", &"head_yaw"] as Array[StringName]:
			pose.set(joint, snappedf(pose.get(joint) as float, steps))
