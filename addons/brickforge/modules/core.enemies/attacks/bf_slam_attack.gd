@tool
class_name BFSlamAttack
extends BFEnemyAttack
## Hits the ground. A wave runs outwards: jump over it.

@export_range(1.0, 40.0, 0.5) var radius: float = 9.0
@export_range(1.0, 40.0, 0.5) var speed: float = 8.0
@export_range(1, 5) var waves: int = 1
@export var color: Color = Color("ffb040")

var _made: int = 0


func get_title() -> String:
	return "Slam"


func _tick(brain: BFEnemyBrain, _delta: float) -> bool:
	if time < _made * 0.7:
		return false
	_made += 1
	brain.character.play_action(&"slam", 0.4)
	BFShockwave.start(brain, make_hit(brain, 5.0), radius, speed, color)
	BF.api.camera.shake(0.35)
	BFAudio.get_default().play_at(&"explosion", brain.character.global_position, 1.2)
	return _made >= waves
