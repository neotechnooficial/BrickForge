@tool
class_name BFHazard
extends BFLevelObject
## Area that hurts: fire, toxic goo, electricity, lava or spikes. Some characters are immune, some kinds can be put out.

## kind -> [color, immunity tag, tag that removes it]
static var kinds: Dictionary[StringName, Array] = {
	&"fire": [Color("ff7a1a"), &"immune_fire", &"ice"], &"toxic": [Color("7ddc3a"), &"immune_toxic", &""],
	&"electric": [Color("ffe95a"), &"electric", &""], &"lava": [Color("ff4a10"), &"immune_fire", &"ice"], &"spikes": [Color("9aa0a8"), &"", &""],
}

@export_enum("fire", "toxic", "electric", "lava", "spikes") var kind: String = "fire"
@export var size: Vector3 = Vector3(2.0, 1.2, 2.0)
## In half hearts.
@export_range(1, 20) var damage: int = 1
## Exact damage when the game counts health in numbers. 0 converts the damage above.
@export_range(0, 1000000) var damage_points: int = 0
## Hits needed to put it out.
@export_range(1, 20) var strength: int = 3
## Seconds on and off. Zero is always on.
@export var on_seconds: float = 0.0
@export var off_seconds: float = 0.0

var _clock: float = 0.0
var _effect: CPUParticles3D
var _hurtbox: BFHurtbox


func _ready() -> void:
	var look: Array = kinds[StringName(kind)]
	var tint: Color = look[0]
	if kind == "spikes":
		for x: int in maxi(int(size.x / 0.4), 1):
			for z: int in maxi(int(size.z / 0.4), 1):
				var cone: CylinderMesh = CylinderMesh.new()
				cone.top_radius = 0.0
				cone.bottom_radius = 0.12
				cone.height = 0.5
				add_child(BFShape.mesh(cone, tint, Vector3((x + 0.5) * 0.4 - size.x * 0.5, 0.25, (z + 0.5) * 0.4 - size.z * 0.5)))
	else:
		var box: BoxMesh = BoxMesh.new()
		box.size = Vector3(size.x, 0.1, size.z)
		add_child(BFShape.mesh(box, tint, Vector3(0.0, 0.05, 0.0), true))
		var spark: BoxMesh = BoxMesh.new()
		spark.size = Vector3.ONE * 0.16
		spark.material = BFShape.material(tint, true)
		_effect = CPUParticles3D.new()
		_effect.mesh = spark
		_effect.amount = clampi(int(size.x * size.z * 5.0), 6, 60)
		_effect.lifetime = 0.8
		_effect.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		_effect.emission_box_extents = Vector3(size.x * 0.5, 0.05, size.z * 0.5)
		_effect.direction = Vector3.UP
		_effect.spread = 10.0
		_effect.gravity = Vector3.ZERO
		_effect.initial_velocity_min = size.y * 0.7
		_effect.initial_velocity_max = size.y * 1.3
		_effect.scale_amount_min = 0.4
		add_child(_effect)
	_hurtbox = BFHurtbox.attach(self, size, _on_hit)
	_hurtbox.filter = func(tags: Array[StringName]) -> bool: return not str(look[2]).is_empty() and look[2] in tags


func is_burning() -> bool:
	return is_enabled and (on_seconds <= 0.0 or fmod(_clock, on_seconds + off_seconds) < on_seconds)


func _physics_process(delta: float) -> void:
	_clock += delta
	var burning: bool = is_burning()
	if _effect != null:
		_effect.emitting = burning
	if not burning:
		return
	var immunity: StringName = kinds[StringName(kind)][1]
	for node: Node in get_tree().get_nodes_in_group(BFCharacter.GROUP):
		var character: BFCharacter = node
		var local: Vector3 = global_transform.affine_inverse() * character.global_position
		if absf(local.x) > size.x * 0.5 or absf(local.z) > size.z * 0.5 or local.y < -0.5 or local.y > size.y or character.has_tag(immunity):
			continue
		var hit: BFHit = BFHit.make(null, damage, [&"heat" if kind in ["fire", "lava"] else StringName(kind)] as Array[StringName]).with_points(damage_points)
		hit.knockback = Vector3(local.x, 0.0, local.z).normalized() * 5.0 + Vector3.UP * 4.0
		character.take_hit(hit)


func _on_hit(hit: BFHit) -> void:
	if not is_enabled or kinds[StringName(kind)][2] not in hit.tags:
		return
	strength -= 1
	BFVfx.get_default().sparkle(global_position + Vector3.UP * 0.5, Color.WHITE, 8)
	if strength <= 0:
		extinguish()


func extinguish() -> void:
	is_enabled = false
	visible = false
	_hurtbox.is_active = false
	BFAudio.get_default().play_at(&"splash", global_position)
	send(&"extinguished")


func get_logic_events() -> Array[StringName]:
	return [&"extinguished"]


func get_logic_actions() -> Array[StringName]:
	var actions: Array[StringName] = super()
	actions.append(&"extinguish")
	return actions


func run_action(action: StringName, argument: Variant = null) -> void:
	if action in [&"extinguish", &"open"]:
		extinguish()
	else:
		super(action, argument)


func describe_for_solver(info: BFSolveInfo) -> void:
	info.required = BFSolveInfo.tag(&"ice") if kind == "fire" else null
	info.reach = maxf(size.x, size.z) * 0.5 + 3.0
	info.disappears = true
	# Hazards that switch off now and then can be crossed.
	if off_seconds <= 0.0:
		info.danger.append([global_transform, size, StringName("immune_" + kind)])
