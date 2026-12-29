@tool
class_name BFFigurePose
extends RefCounted
## Joint angles of a figure in radians. Positive arm and leg angles swing forward.

## One-time animations, for menus and settings.
const ACTIONS: Array[StringName] = [
	&"attack_1", &"attack_2", &"attack_3", &"punch_right", &"punch_left", &"stab", &"overhead", &"kick", &"spin", &"shoot", &"slam", &"throw", &"cast",
	&"hurt", &"flip", &"roll", &"celebrate", &"dance", &"wave", &"talk", &"yawn", &"scratch", &"tap", &"scared",
]
## Pose of a [BFMoveMode] -> the activity that looks like it.
const MODE_POSES: Dictionary[String, BFCharacter.Mode] = {
	"fly": BFCharacter.Mode.FLY, "swim": BFCharacter.Mode.SWIM, "climb": BFCharacter.Mode.CLIMB, "hang": BFCharacter.Mode.HANG, "seated": BFCharacter.Mode.SEATED,
}

var right_arm: float = 0.0
var left_arm: float = 0.0
var right_leg: float = 0.0
var left_leg: float = 0.0
var torso_lean: float = 0.0
var torso_twist: float = 0.0
var head_yaw: float = 0.0
var head_pitch: float = 0.0
var body_pitch: float = 0.0
var body_roll: float = 0.0
var lift: float = 0.0


static func compute(character: BFCharacter, clock: float, stride: float, action: StringName, progress: float) -> BFFigurePose:
	var pose: BFFigurePose = BFFigurePose.new()
	var speed: float = Vector2(character.velocity.x, character.velocity.z).length()
	var mode: BFCharacter.Mode = character.mode
	if mode == BFCharacter.Mode.CUSTOM:
		mode = MODE_POSES.get(character.move_mode.pose, BFCharacter.Mode.NORMAL)
	match mode:
		BFCharacter.Mode.FLY:
			pose.body_pitch = clampf(speed * 0.12, 0.1, 1.1)
			pose.right_arm = 2.7 if speed > 1.0 else 0.4
			pose.left_arm = -0.3
			pose.lift = sin(clock * 2.5) * 0.06
		BFCharacter.Mode.SWIM:
			pose.body_pitch = 1.1 if speed > 0.5 else 0.2
			pose.right_arm = fposmod(clock * 5.0, TAU)
			pose.left_arm = fposmod(clock * 5.0 + PI, TAU)
			pose.right_leg = sin(clock * 9.0) * 0.4
			pose.left_leg = -pose.right_leg
		BFCharacter.Mode.CLIMB:
			var reach: float = sin(clock * 9.0) * minf(absf(character.velocity.y), 1.0)
			pose.right_arm = 2.5 + reach * 0.5
			pose.left_arm = 2.5 - reach * 0.5
			pose.right_leg = 0.4 - reach * 0.5
			pose.left_leg = 0.4 + reach * 0.5
		BFCharacter.Mode.HANG, BFCharacter.Mode.SWING:
			pose.right_arm = PI
			pose.left_arm = PI
			pose.body_pitch = -character.move_state.swing_angle if mode == BFCharacter.Mode.SWING else 0.0
		BFCharacter.Mode.DOWNED:
			pose.body_pitch = 1.45
			pose.lift = -character.def.height * 0.34
			pose.right_arm = 2.6 + sin(clock * 2.0) * 0.15
			pose.left_arm = 0.3
			pose.right_leg = 0.15
			pose.head_pitch = -0.4 + sin(clock * 2.0) * 0.1
		BFCharacter.Mode.SEATED:
			pose.right_leg = 1.4
			pose.left_leg = 1.4
			pose.right_arm = 0.9
			pose.left_arm = 0.9
		_:
			if not character.is_grounded() and mode == BFCharacter.Mode.NORMAL and character.mode != BFCharacter.Mode.CUSTOM:
				var rising: bool = character.velocity.y > 0.0
				pose.right_arm = 2.4 if rising else 2.9
				pose.left_arm = 0.6 if rising else 2.9
				pose.right_leg = 0.5
				pose.left_leg = -0.5
			elif speed > 0.4:
				var swing: float = sin(stride) * minf(speed / 4.0, 1.0)
				pose.right_leg = swing * 0.95
				pose.left_leg = -swing * 0.95
				pose.right_arm = -swing * 0.9
				pose.left_arm = swing * 0.9
				pose.torso_lean = minf(speed * 0.02, 0.14)
				pose.lift = absf(cos(stride)) * 0.05
			else:
				pose.right_arm = sin(clock * 2.0) * 0.05
				pose.left_arm = -pose.right_arm
				# Look around from time to time.
				pose.head_yaw = sin(clock * 0.7) * 0.5 * smoothstep(0.5, 0.9, sin(clock * 0.31))
	if character.carried != null:
		pose.right_arm = 2.6
		pose.left_arm = 2.6
	if character.is_blocking:
		pose.right_arm = 1.7
		pose.left_arm = 1.2
	if character.busy_with != null:
		_use(pose, character.busy_with.use_animation, clock)
	if character.stun_time > 0.4:
		pose.head_yaw = sin(clock * 6.0) * 0.6
		pose.body_roll = sin(clock * 5.0) * 0.12
	_act(pose, action, progress)
	return pose


static func _use(pose: BFFigurePose, animation: StringName, clock: float) -> void:
	match animation:
		&"build":
			pose.right_arm = 1.2 + sin(clock * 22.0) * 0.5
			pose.left_arm = 1.2 - sin(clock * 22.0) * 0.5
			pose.torso_lean = 0.25
		&"force":
			pose.right_arm = 1.5 + sin(clock * 4.0) * 0.1
		&"dig":
			pose.right_arm = 0.9 + sin(clock * 12.0) * 0.7
			pose.left_arm = pose.right_arm
			pose.torso_lean = 0.45
		&"push":
			pose.right_arm = 1.5
			pose.left_arm = 1.5
			pose.torso_lean = 0.3
		_:
			pose.right_arm = 1.3 + sin(clock * 10.0) * 0.15
			pose.left_arm = 1.3 - sin(clock * 10.0) * 0.15


static func _act(pose: BFFigurePose, action: StringName, progress: float) -> void:
	# Rises quickly, then returns.
	var strike: float = sin(minf(progress * 1.6, 1.0) * PI)
	match action:
		&"attack_1":
			pose.right_arm = lerpf(2.6, 0.3, minf(progress * 2.5, 1.0))
			pose.torso_twist = -strike * 0.5
		&"attack_2":
			pose.right_arm = 1.4
			pose.torso_twist = lerpf(-0.9, 0.9, minf(progress * 2.2, 1.0))
		&"attack_3":
			pose.right_arm = lerpf(3.0, 0.2, minf(progress * 2.0, 1.0))
			pose.left_arm = pose.right_arm
			pose.torso_lean = strike * 0.5
			pose.lift = strike * 0.35
		&"punch_right":
			pose.right_arm = lerpf(0.2, 1.6, minf(progress * 4.0, 1.0))
			pose.left_arm = 1.0
			pose.torso_twist = strike * 0.5
		&"punch_left":
			pose.left_arm = lerpf(0.2, 1.6, minf(progress * 4.0, 1.0))
			pose.right_arm = 1.0
			pose.torso_twist = -strike * 0.5
		&"stab":
			pose.right_arm = 1.5
			pose.torso_twist = lerpf(-0.6, 0.5, minf(progress * 3.0, 1.0))
			pose.torso_lean = strike * 0.35
		&"overhead":
			pose.right_arm = lerpf(3.1, 0.3, clampf((progress - 0.25) * 3.0, 0.0, 1.0))
			pose.left_arm = pose.right_arm
			pose.torso_lean = strike * 0.45
		&"kick":
			pose.right_leg = strike * 1.7
			pose.torso_lean = -strike * 0.3
			pose.left_arm = 0.8
			pose.right_arm = -0.6
		&"spin":
			pose.right_arm = 1.5
			pose.left_arm = 1.5
			pose.torso_twist = progress * TAU
		&"shoot":
			pose.right_arm = 1.55
			pose.torso_lean = -strike * 0.1
		&"hurt":
			pose.torso_lean = -strike * 0.5
			pose.head_pitch = -strike * 0.4
		&"flip":
			pose.body_pitch = progress * TAU
		&"roll":
			pose.body_pitch = progress * TAU
			pose.lift = -0.3
		&"slam":
			pose.right_arm = lerpf(3.0, 0.4, progress)
			pose.left_arm = pose.right_arm
			pose.torso_lean = strike * 0.6
		&"throw":
			pose.right_arm = lerpf(3.0, 0.8, progress)
			pose.left_arm = pose.right_arm
		&"cast":
			pose.right_arm = 1.2 + strike * 1.4
			pose.torso_lean = -strike * 0.15
		&"climb_up":
			pose.right_arm = lerpf(3.0, 0.2, progress)
			pose.left_arm = pose.right_arm
			pose.right_leg = strike
		&"celebrate":
			pose.right_arm = 2.9 + sin(progress * 40.0) * 0.2
			pose.left_arm = 2.9 - sin(progress * 40.0) * 0.2
			pose.lift = absf(sin(progress * 14.0)) * 0.3
		&"wave":
			pose.right_arm = 2.7 + sin(progress * 30.0) * 0.3
		&"talk":
			pose.right_arm = 0.8 + sin(progress * 20.0) * 0.5
			pose.head_pitch = sin(progress * 26.0) * 0.1
		&"scared":
			pose.right_arm = 2.2
			pose.left_arm = 2.2
			pose.torso_lean = -0.25 + sin(progress * 50.0) * 0.06
		&"scratch":
			pose.right_arm = 2.5 + sin(progress * 45.0) * 0.15
			pose.head_pitch = 0.2
		&"yawn":
			pose.right_arm = 2.4 * strike
			pose.head_pitch = -0.4 * strike
			pose.torso_lean = -0.2 * strike
		&"dance":
			pose.right_arm = 1.6 + sin(progress * 25.0) * 1.1
			pose.left_arm = 1.6 - sin(progress * 25.0) * 1.1
			pose.body_roll = sin(progress * 25.0) * 0.15
			pose.lift = absf(sin(progress * 25.0)) * 0.12
		&"tap":
			pose.right_leg = absf(sin(progress * 25.0)) * 0.25
			pose.right_arm = 0.7
			pose.left_arm = 0.7
