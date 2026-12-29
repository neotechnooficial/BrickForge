@tool
class_name BFJumpAttack
extends BFEnemyAttack
## Jumps onto a hero, or to a place of the arena. A red circle shows where it lands.

@export_enum("hero", "random place", "home") var goal: String = "hero"
@export_range(0.3, 3.0, 0.1) var seconds: float = 1.0
@export_range(1.0, 15.0, 0.5) var jump_height: float = 5.0
@export_range(0.5, 8.0, 0.1) var radius: float = 2.6

var _from: Vector3
var _to: Vector3
var _mark: BFDangerMark


func get_title() -> String:
	return "Jump"


func _begin(brain: BFEnemyBrain) -> void:
	_from = brain.character.global_position
	_to = brain.home
	if goal == "hero" and brain.target != null:
		_to = brain.target.global_position
	elif goal == "random place":
		_to = pick_point(brain)
	_to = BFDangerMark.find_ground(brain.character, _to)
	_mark = BFDangerMark.show_at(brain.level, _to, radius, seconds)
	brain.character.face_towards(_to)
	brain.character.mode = BFCharacter.Mode.LOCKED
	BFAudio.get_default().play_at(&"jump", _from, 0.5)


func _tick(brain: BFEnemyBrain, _delta: float) -> bool:
	var share: float = minf(time / seconds, 1.0)
	brain.character.velocity = Vector3.ZERO
	brain.character.global_position = _from.lerp(_to, share) + Vector3.UP * sin(share * PI) * jump_height
	if share < 1.0:
		return false
	hit_area(brain, _to + Vector3.UP * 0.5, radius)
	BFVfx.get_default().ring(_to, Color("ffb040"), radius)
	BF.api.camera.shake(0.45)
	BFAudio.get_default().play_at(&"explosion", _to)
	return true


func _end(brain: BFEnemyBrain) -> void:
	if brain.character.mode == BFCharacter.Mode.LOCKED:
		brain.character.mode = BFCharacter.Mode.NORMAL
	if is_instance_valid(_mark):
		_mark.queue_free()
