@tool
class_name BFChargeAttack
extends BFEnemyAttack
## Runs in a straight line. A wall stops the charge and dazes the boss.

@export_range(4.0, 40.0, 0.5) var speed: float = 13.0
@export_range(0.2, 5.0, 0.1) var seconds: float = 1.3
@export_range(0.0, 10.0, 0.1) var daze_at_wall: float = 2.5

var _direction: Vector3
var _hit_wait: float = 0.0


func get_title() -> String:
	return "Charge"


func _begin(brain: BFEnemyBrain) -> void:
	_direction = brain.character.facing
	if brain.target != null:
		_direction = ((brain.target.global_position - brain.character.global_position) * Vector3(1.0, 0.0, 1.0)).normalized()


func _tick(brain: BFEnemyBrain, delta: float) -> bool:
	var who: BFCharacter = brain.character
	who.facing = _direction
	who.velocity.x = _direction.x * speed
	who.velocity.z = _direction.z * speed
	who.intent.move = _direction
	_hit_wait -= delta
	if _hit_wait <= 0.0 and hit_area(brain, who.global_position + _direction * who.def.radius + Vector3.UP * 0.8, who.def.radius + 0.7) > 0:
		_hit_wait = 0.4
	if time > 0.1 and who.is_on_wall() and who.get_wall_normal().dot(_direction) < -0.5:
		BF.api.camera.shake(0.5)
		BFVfx.get_default().brick_burst(who.global_position + _direction, [Color("8a8f98")], 8)
		BFAudio.get_default().play_at(&"explosion", who.global_position, 1.3)
		if daze_at_wall > 0.0:
			who.stun(daze_at_wall)
			rest_seconds = maxf(rest_seconds, daze_at_wall)
		return true
	return time > seconds
