@tool
class_name BFRevivePoint
extends BFInteractable
## Lies on a character who is down. A friend holds special here to help it up.
## [BFDeathPolicy] decides how fast that is.

var victim: BFCharacter
## 0 to 1.
var progress: float = 0.0

var _label: Label3D = Label3D.new()


static func create(character: BFCharacter) -> BFRevivePoint:
	var point: BFRevivePoint = BFRevivePoint.new()
	point.victim = character
	return point


func _init() -> void:
	radius = 1.5
	use_animation = &"build"
	# Helping a friend comes before levers and doors.
	use_priority = 10.0


func _ready() -> void:
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.font_size = 96
	_label.outline_size = 28
	_label.pixel_size = 0.006
	_label.position.y = 1.5
	add_child(_label)


func can_use(character: BFCharacter) -> bool:
	return is_instance_valid(victim) and victim.is_down() and character != victim and character.team == victim.team and super(character)


## Friends who hold special right now.
func get_helpers() -> Array[BFCharacter]:
	return users.filter(func(user: Variant) -> bool: return is_instance_valid(user) and (user as BFCharacter).is_alive())


func is_being_helped() -> bool:
	return not get_helpers().is_empty()


func _physics_process(unscaled_delta: float) -> void:
	if not is_instance_valid(victim) or not victim.is_down():
		queue_free()
		return
	global_position = victim.global_position
	var delta: float = BF.api.time.scaled_delta(victim.time_group, unscaled_delta)
	var policy: BFDeathPolicy = BF.service(&"death_policy")
	var helpers: Array[BFCharacter] = get_helpers()
	if not helpers.is_empty():
		progress += policy.get_revive_speed(victim, helpers) * delta
		if progress >= 1.0:
			victim.revive(helpers[0])
			return
		_label.text = "%d%%" % int(progress * 100.0)
		_label.modulate = Color("7dff8a")
	else:
		progress = maxf(progress - policy.get_revive_drain(victim) * delta, 0.0)
		var is_giving_up: bool = victim.give_up_share > 0.0
		if is_giving_up:
			_label.text = tr("Giving up…")
		else:
			_label.text = str(ceili(victim.downed_time)) if victim.has_downed_limit() else ""
		_label.modulate = Color("ff5a5a") if is_giving_up or victim.downed_time < 5.0 else Color.WHITE
