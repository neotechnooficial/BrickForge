@tool
class_name BFEnemyAttack
extends Resource
## One attack of a boss or mini boss. Extend it to make a new one and register it in "enemy_attacks".
## A copy is made for every use, so an attack may keep its own state.

## Seconds of warning.
@export_range(0.0, 5.0, 0.1) var warning: float = 0.7
## Seconds the boss rests afterwards. Players can hit it then.
@export_range(0.0, 10.0, 0.1) var rest_seconds: float = 1.4
## In half hearts.
@export_range(0, 20) var damage: int = 2
## Exact damage when the game counts health in numbers. 0 converts the damage above.
@export_range(0, 1000000) var damage_points: int = 0
@export var tags: Array[StringName] = []
## How often it is chosen when attacks are random.
@export_range(0.0, 10.0, 0.1) var weight: float = 1.0
@export var taunt: String = ""

var time: float = 0.0
var has_started: bool = false


## Name in the editor.
func get_title() -> String:
	return "Attack"


## The warning is shown now.
func _warn(brain: BFEnemyBrain) -> void:
	BFVfx.get_default().ring(brain.character.global_position, Color("ff4030"), brain.character.def.radius + 1.0, maxf(warning, 0.1))
	brain.character.play_action(&"windup", warning + 0.1)


## The warning is over.
func _begin(_brain: BFEnemyBrain) -> void:
	pass


## Return true when the attack is finished. [param time] counts from the end of the warning.
func _tick(_brain: BFEnemyBrain, _delta: float) -> bool:
	return true


## Finished or interrupted. Clean up here.
func _end(_brain: BFEnemyBrain) -> void:
	pass


func start(brain: BFEnemyBrain) -> void:
	time = -warning
	if brain.target != null:
		brain.character.face_towards(brain.target.global_position)
	if not taunt.is_empty():
		BFHud.show_message("%s: %s" % [brain.character.def.display_name, brain.tr(taunt)], 2.5)
	_warn(brain)


func update(brain: BFEnemyBrain, delta: float) -> bool:
	time += delta
	if time < 0.0:
		return false
	if not has_started:
		has_started = true
		_begin(brain)
	if _tick(brain, delta):
		_end(brain)
		return true
	return false


func stop(brain: BFEnemyBrain) -> void:
	_end(brain)


func make_hit(brain: BFEnemyBrain, push: float = 6.0) -> BFHit:
	var hit: BFHit = BFHit.make(brain.character, damage, tags.duplicate()).with_points(damage_points)
	hit.is_heavy = true
	hit.pushes_away = push
	return hit


func hit_area(brain: BFEnemyBrain, center: Vector3, radius: float) -> int:
	return (BF.service(&"combat") as BFCombatSystem).hit_area(center, radius, make_hit(brain))


## A point inside the arena.
static func pick_point(brain: BFEnemyBrain) -> Vector3:
	var angle: float = randf() * TAU
	return brain.home + Vector3(cos(angle), 0.0, sin(angle)) * sqrt(randf()) * brain.arena_radius * 0.8
