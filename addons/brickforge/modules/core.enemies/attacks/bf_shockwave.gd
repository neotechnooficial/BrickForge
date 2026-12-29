@tool
class_name BFShockwave
extends Node3D
## Ring that runs along the ground. Characters in the air are safe.

const HEIGHT: float = 0.6

var hit: BFHit
var speed: float
var limit: float

var _radius: float = 0.4
var _mesh: MeshInstance3D
var _done: Array[BFCharacter] = []


static func start(brain: BFEnemyBrain, damage: BFHit, radius: float, wave_speed: float, color: Color) -> BFShockwave:
	var wave: BFShockwave = BFShockwave.new()
	wave.hit = damage
	wave.limit = radius
	wave.speed = wave_speed
	var ring: TorusMesh = TorusMesh.new()
	ring.inner_radius = 0.9
	ring.outer_radius = 1.0
	ring.rings = 40
	wave._mesh = BFShape.mesh(ring, color, Vector3.UP * 0.15, true)
	wave.add_child(wave._mesh)
	brain.level.add_effect(wave)
	wave.global_position = brain.character.global_position
	return wave


func _physics_process(unscaled_delta: float) -> void:
	_radius += speed * BF.api.time.scaled_delta(&"enemies", unscaled_delta)
	_mesh.scale = Vector3(_radius, 2.5, _radius)
	for box: BFHurtbox in BFHurtbox.get_all(self):
		var who: BFCharacter = box.get_parent() as BFCharacter
		if who == null or who in _done or who.team == &"enemy":
			continue
		var offset: Vector3 = who.global_position - global_position
		if absf(Vector2(offset.x, offset.z).length() - _radius) < 0.45 and offset.y > -1.0 and offset.y < HEIGHT:
			_done.append(who)
			hit.position = global_position
			hit.knockback = (offset * Vector3(1.0, 0.0, 1.0)).normalized() * hit.pushes_away + Vector3.UP * 4.0
			who.take_hit(hit)
	if _radius >= limit:
		queue_free()
