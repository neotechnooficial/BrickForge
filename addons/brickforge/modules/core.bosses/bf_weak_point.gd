@tool
class_name BFWeakPoint
extends Node3D
## Glowing spot on a boss.

signal broken

var hits_left: int = 2
var hurtbox: BFHurtbox

var _mesh: MeshInstance3D
var _clock: float = 0.0


func _ready() -> void:
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = 0.28
	ball.height = 0.56
	_mesh = BFShape.mesh(ball, Color("ff4060"), Vector3.ZERO, true)
	add_child(_mesh)
	hurtbox = BFHurtbox.attach(self, Vector3.ONE * 0.8, _on_hit)
	hurtbox.position.y = -0.4
	hurtbox.team = &"enemy"
	hurtbox.is_priority_target = true


func _process(delta: float) -> void:
	_clock += delta
	_mesh.scale = Vector3.ONE * (1.0 + sin(_clock * 6.0) * 0.15)


func _on_hit(hit: BFHit) -> void:
	if hit.amount <= 0:
		return
	hits_left -= 1
	BFVfx.get_default().sparkle(global_position, Color("ff8090"), 12)
	BFAudio.get_default().play_at(&"hit", global_position, 1.3)
	if hits_left <= 0:
		broken.emit()
		queue_free()
