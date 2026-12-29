@tool
class_name BFProjectile
extends Node3D
## Flying shot or thrown object.

const GRAVITY: float = 20.0

var source: BFCharacter
var velocity: Vector3
var speed: float = 18.0
var gravity_scale: float = 0.0
var damage: int = 1
## Exact damage for games that count health in numbers. 0 converts [member damage].
var damage_points: int = 0
var tags: Array[StringName] = []
var blast_radius: float = 0.0
var color: Color = Color.RED
var size: float = 0.14
var max_seconds: float = 4.0
## Turns towards this target while flying.
var homing_target: BFHurtbox
## Team of the shooter. Kept separately because deflecting changes it.
var team: StringName

var _age: float = 0.0


func _ready() -> void:
	if source != null and team.is_empty():
		team = source.team
	var sphere: SphereMesh = SphereMesh.new()
	sphere.radius = size
	sphere.height = size * 2.0
	sphere.radial_segments = 12
	sphere.rings = 6
	add_child(BFShape.mesh(sphere, color, Vector3.ZERO, true))


func _physics_process(delta: float) -> void:
	_age += delta
	velocity.y -= GRAVITY * gravity_scale * delta
	if is_instance_valid(homing_target) and homing_target.is_active:
		var wanted: Vector3 = (homing_target.get_center() - global_position).normalized() * velocity.length()
		velocity = velocity.lerp(wanted, minf(6.0 * delta, 1.0)).normalized() * velocity.length()
	var from: Vector3 = global_position
	var to: Vector3 = from + velocity * delta
	if _age > max_seconds:
		queue_free()
		return
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, to, BF.LAYER_WORLD | BF.LAYER_OBJECTS)
	var wall: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if not wall.is_empty():
		to = wall["position"]
	var target: BFHurtbox = _find_target(to)
	global_position = to
	if target != null or not wall.is_empty():
		_impact(target)


func _find_target(point: Vector3) -> BFHurtbox:
	for box: BFHurtbox in BFHurtbox.get_all(self):
		if box.get_parent() == source or (not box.team.is_empty() and box.team == team):
			continue
		if box.distance_to(point) <= size + 0.12:
			return box
	return null


func _impact(target: BFHurtbox) -> void:
	var shooter: BFCharacter = source if is_instance_valid(source) else null
	var hit: BFHit = BFHit.make(shooter, damage, tags).with_points(damage_points)
	hit.position = global_position
	hit.is_projectile = true
	hit.knockback = velocity.normalized() * 3.0
	if blast_radius > 0.0:
		(BF.service(&"combat") as BFCombatSystem).hit_area(global_position, blast_radius, hit)
		BFVfx.get_default().explosion(global_position, blast_radius)
		BFAudio.get_default().play_at(&"explosion", global_position)
		BF.api.camera.shake(0.35)
	elif target != null:
		var defender: BFCharacter = target.get_parent() as BFCharacter
		if defender != null and defender.try_deflect(self):
			return
		target.receive(hit)
	BFVfx.get_default().sparkle(global_position, color, 6)
	queue_free()
