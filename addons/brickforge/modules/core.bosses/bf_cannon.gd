@tool
class_name BFCannon
extends BFInteractable
## Fires a heavy shot at a boss, a strong enemy or a chosen object.

## Object to aim at. Empty aims at the boss or the closest enemy.
@export var target: StringName = &""
@export_range(1, 100) var damage: int = 8
## Exact damage when the game counts health in numbers. 0 converts the damage above.
@export_range(0, 1000000) var damage_points: int = 0
@export var tags: Array[StringName] = [&"cannon", &"explosive"]
@export_range(0.5, 60.0, 0.5) var reload_seconds: float = 6.0
## 0 has no limit.
@export_range(0, 50) var shots: int = 0
@export var color: Color = Color("3a3f4a")

var _wait: float = 0.0
var _fired: int = 0
var _barrel: Node3D = Node3D.new()


func _ready() -> void:
	var base: Node3D = BFShape.brick(Vector3(1.2, 0.48, 1.6), Color("7a5230"))
	add_child(base)
	_barrel.position.y = 0.8
	add_child(_barrel)
	var tube: MeshInstance3D = BFShape.cylinder(0.32, 1.7, color)
	tube.rotation.x = PI * 0.5
	tube.position = Vector3(0.0, 0.0, 0.3)
	_barrel.add_child(tube)
	add_child(BFShape.body(Vector3(1.2, 1.0, 1.6), BF.LAYER_OBJECTS))


func can_use(character: BFCharacter) -> bool:
	return _wait <= 0.0 and (shots == 0 or _fired < shots) and super(character)


func _process(delta: float) -> void:
	if level == null or Engine.is_editor_hint():
		return
	if _wait > 0.0:
		_wait -= delta
		if _wait <= 0.0:
			BFVfx.get_default().sparkle(global_position + Vector3.UP * 1.4, Color("ffe95a"), 8)
	var goal: Vector3 = _find_goal()
	if goal != Vector3.INF:
		var direction: Vector3 = (goal - _barrel.global_position) * Vector3(1.0, 0.3, 1.0)
		if direction.length_squared() > 0.1:
			_barrel.global_basis = _barrel.global_basis.orthonormalized().slerp(Basis.looking_at(-direction.normalized()), minf(4.0 * delta, 1.0))


func _find_goal() -> Vector3:
	if not target.is_empty():
		var object: BFLevelObject = level.find_object(target)
		if object is BFBoss:
			return _get_center((object as BFBoss).character)
		return object.global_position + Vector3.UP if object != null else Vector3.INF
	if is_instance_valid(BFBoss.current):
		return _get_center(BFBoss.current.character)
	var best: Vector3 = Vector3.INF
	for brain: BFEnemyBrain in BFEnemySystem.get_default().brains:
		var place: Vector3 = _get_center(brain.character)
		if place.distance_to(global_position) < best.distance_to(global_position):
			best = place
	return best


static func _get_center(character: Variant) -> Vector3:
	return (character as BFCharacter).hurtbox.get_center() if is_instance_valid(character) else Vector3.INF


func _on_begin(character: BFCharacter) -> void:
	character.stop_using()
	_wait = reload_seconds
	_fired += 1
	var shot: BFProjectile = BFProjectile.new()
	shot.source = character
	shot.team = character.team
	shot.damage = damage
	shot.damage_points = damage_points
	shot.tags = tags.duplicate()
	shot.size = 0.32
	shot.color = color
	shot.speed = 24.0
	shot.blast_radius = 1.4
	var muzzle: Vector3 = _barrel.global_position + _barrel.global_basis.z * 1.4
	var goal: Vector3 = _find_goal()
	shot.velocity = ((goal - muzzle).normalized() if goal != Vector3.INF else global_basis.z) * shot.speed
	level.add_effect(shot)
	shot.global_position = muzzle
	BF.api.camera.shake(0.25)
	BFVfx.get_default().sparkle(muzzle, Color("ffb040"), 14)
	BFAudio.get_default().play_at(&"explosion", muzzle, 1.4)
	activate(character)
	send(&"fired")
	if shots > 0 and _fired >= shots:
		send(&"empty")


func get_logic_events() -> Array[StringName]:
	return [&"activated", &"fired", &"empty"]
