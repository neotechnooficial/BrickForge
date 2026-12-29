@tool
class_name BFVolleyAttack
extends BFEnemyAttack
## Several shots, as a fan or one after the other.

@export_range(1, 40) var shots: int = 5
## Angle of the fan in degrees. 360 shoots in all directions.
@export_range(0.0, 360.0, 5.0) var spread: float = 50.0
## Seconds between shots. 0 fires all at once.
@export_range(0.0, 2.0, 0.05) var pause: float = 0.0
@export_range(2.0, 40.0, 0.5) var speed: float = 10.0
@export var color: Color = Color("ff5030")
@export_range(0.05, 1.0, 0.01) var size: float = 0.22
@export_range(0.0, 5.0, 0.1) var blast_radius: float = 0.0
@export var is_homing: bool = false
@export_range(1, 6) var rounds: int = 1

var _fired: int = 0


func get_title() -> String:
	return "Volley"


func _tick(brain: BFEnemyBrain, _delta: float) -> bool:
	var total: int = shots * rounds
	if brain.target != null:
		brain.character.face_towards(brain.target.global_position)
	while _fired < total and time >= _fired * pause + floorf(float(_fired) / shots) * 0.7:
		_fire(brain, _fired % shots)
		_fired += 1
	return _fired >= total


func _fire(brain: BFEnemyBrain, index: int) -> void:
	var origin: Vector3 = brain.character.get_context().get_origin()
	var direction: Vector3 = brain.character.facing
	if brain.target != null and spread < 180.0:
		direction = (brain.target.hurtbox.get_center() - origin).normalized()
	var share: float = float(index) / shots if spread >= 360.0 else (float(index) / maxi(shots - 1, 1) - 0.5 if shots > 1 else 0.0)
	var shot: BFProjectile = BFProjectile.new()
	shot.speed = speed
	shot.color = color
	shot.size = size
	shot.damage = damage
	shot.damage_points = damage_points
	shot.tags = tags.duplicate()
	shot.blast_radius = blast_radius
	if is_homing and brain.target != null:
		shot.homing_target = brain.target.hurtbox
	brain.character.play_action(&"shoot", 0.25)
	brain.character.get_context().spawn_projectile(shot, direction.rotated(Vector3.UP, deg_to_rad(spread) * share))
	BFAudio.get_default().play_at(&"shoot", origin, 0.8)
