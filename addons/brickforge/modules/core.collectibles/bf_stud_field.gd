@tool
class_name BFStudField
extends Node3D
## All studs and hearts of a level. One node handles thousands of them.

static var current: BFStudField

const HEART: int = -1
const DROP_SECONDS: float = 9.0

class Stud:
	extends RefCounted
	var kind: int
	var position: Vector3
	var velocity: Vector3
	var floor_height: float
	## Seconds until it disappears. Placed studs never do.
	var life: float = INF
	## Cannot be picked up yet.
	var wait: float = 0.0
	var is_resting: bool = false
	var is_pulled: bool = false


var _studs: Array[Stud] = []
var _meshes: Dictionary[int, MultiMesh] = {}
var _spin: float = 0.0
var _level: BFLevelBase


func _init(level: BFLevelBase) -> void:
	_level = level


func _enter_tree() -> void:
	current = self


func _exit_tree() -> void:
	if current == self:
		current = null


func _ready() -> void:
	var economy: BFEconomy = BF.service(&"economy")
	for index: int in economy.stud_kinds.size():
		_add_mesh(index, BFStudKind.get_mesh(), economy.stud_kinds[index][2])
	var heart: SphereMesh = SphereMesh.new()
	heart.radius = 0.2
	heart.height = 0.36
	_add_mesh(HEART, heart, Color("e8344a"))


func _add_mesh(kind: int, mesh: Mesh, color: Color) -> void:
	var multimesh: MultiMesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = multimesh
	node.material_override = BFStudKind.make_material(color)
	add_child(node)
	_meshes[kind] = multimesh


## A stud that waits to be found.
func place(point: Vector3, kind: int) -> void:
	var stud: Stud = Stud.new()
	stud.kind = kind
	stud.position = point
	stud.is_resting = true
	_studs.append(stud)


## Studs fly out of a point.
func drop(point: Vector3, value: int, pickup_wait: float = 0.25) -> void:
	if value <= 0:
		return
	var economy: BFEconomy = BF.service(&"economy")
	for kind: int in economy.split(value):
		_launch(point, kind, pickup_wait)


func drop_heart(point: Vector3) -> void:
	_launch(point, HEART, 0.25)


func get_placed_value() -> int:
	var economy: BFEconomy = BF.service(&"economy")
	var total: int = 0
	for stud: Stud in _studs:
		if stud.kind != HEART and stud.life == INF:
			total += economy.get_value(stud.kind)
	return total


func get_count() -> int:
	return _studs.size()


func _launch(point: Vector3, kind: int, pickup_wait: float) -> void:
	var stud: Stud = Stud.new()
	stud.kind = kind
	stud.position = point
	var angle: float = randf() * TAU
	stud.velocity = Vector3(cos(angle), 0.0, sin(angle)) * randf_range(0.8, 2.6) + Vector3.UP * randf_range(4.0, 6.5)
	stud.life = DROP_SECONDS
	stud.wait = pickup_wait
	# Look for the ground where the stud will come down, about half a second later.
	var landing: Vector3 = point + Vector3(stud.velocity.x, 0.0, stud.velocity.z) * 0.5
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(landing + Vector3.UP * 0.5, landing + Vector3.DOWN * 30.0, BF.LAYER_WORLD)
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		stud.velocity = Vector3(0.0, stud.velocity.y, 0.0)
		stud.floor_height = point.y - 0.2
	else:
		stud.floor_height = (hit["position"] as Vector3).y + 0.2
	_studs.append(stud)


func _physics_process(delta: float) -> void:
	var economy: BFEconomy = BF.service(&"economy")
	var collectors: Array[BFCharacter] = []
	for character: BFCharacter in _level.get_party():
		if character.is_alive():
			collectors.append(character)
	var index: int = 0
	while index < _studs.size():
		var stud: Stud = _studs[index]
		stud.life -= delta
		stud.wait -= delta
		var picker: BFCharacter = _find_picker(stud, collectors, economy, delta) if stud.wait <= 0.0 else null
		if picker != null:
			_pick_up(stud, picker, economy)
		if picker != null or stud.life <= 0.0:
			# Order does not matter, so fill the gap with the last stud.
			_studs[index] = _studs[-1]
			_studs.pop_back()
			continue
		if not stud.is_resting and not stud.is_pulled:
			_fall(stud, delta)
		index += 1


func _find_picker(stud: Stud, collectors: Array[BFCharacter], economy: BFEconomy, delta: float) -> BFCharacter:
	for character: BFCharacter in collectors:
		var goal: Vector3 = character.global_position + Vector3.UP * 0.6
		var distance: float = maxf(goal.distance_to(stud.position) - character.reach_bonus, 0.0)
		if distance > economy.magnet_radius:
			continue
		if stud.kind == HEART and character.health >= character.get_max_health():
			continue
		if distance < economy.pickup_radius:
			return character
		stud.is_pulled = true
		stud.position = stud.position.move_toward(goal, (11.0 + character.reach_bonus * 8.0) * delta)
		return null
	if stud.is_pulled:
		stud.is_pulled = false
		stud.velocity = Vector3.ZERO
	return null


func _pick_up(stud: Stud, character: BFCharacter, economy: BFEconomy) -> void:
	if stud.kind == HEART:
		character.heal(2)
		BFAudio.get_default().play(&"heart")
		return
	economy.collect(character, economy.get_value(stud.kind))
	BFAudio.get_default().play_stud()


func _fall(stud: Stud, delta: float) -> void:
	stud.velocity.y -= 16.0 * delta
	stud.position += stud.velocity * delta
	if stud.position.y <= stud.floor_height and stud.velocity.y < 0.0:
		stud.position.y = stud.floor_height
		stud.velocity = Vector3(stud.velocity.x * 0.5, -stud.velocity.y * 0.45, stud.velocity.z * 0.5)
		if stud.velocity.y < 0.8:
			stud.is_resting = true


func _process(delta: float) -> void:
	_spin += delta * 3.0
	var counts: Dictionary[int, int] = {}
	for stud: Stud in _studs:
		counts[stud.kind] = counts.get(stud.kind, 0) + 1
	for kind: int in _meshes:
		var needed: int = counts.get(kind, 0)
		if _meshes[kind].instance_count < needed:
			_meshes[kind].instance_count = needed + 64
		_meshes[kind].visible_instance_count = needed
	var next: Dictionary[int, int] = {}
	var turned: Basis = Basis(Vector3.UP, _spin) * Basis(Vector3.RIGHT, PI * 0.5)
	for stud: Stud in _studs:
		var slot: int = next.get(stud.kind, 0)
		next[stud.kind] = slot + 1
		# Blink shortly before disappearing.
		var shown: bool = stud.life > 2.5 or fmod(stud.life, 0.25) > 0.1
		_meshes[stud.kind].set_instance_transform(slot, Transform3D(turned if shown else Basis.from_scale(Vector3.ONE * 0.001), stud.position))
