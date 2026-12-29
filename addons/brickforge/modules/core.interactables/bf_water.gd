@tool
class_name BFWater
extends BFLevelObject
## Water to swim in. Ice powers freeze it for a while.

@export var size: Vector3 = Vector3(8.0, 2.4, 8.0)
@export var color: Color = Color(0.15, 0.5, 0.85, 0.55)
@export var can_freeze: bool = true
## 0 stays frozen.
@export var frozen_seconds: float = 12.0

const GROUP: StringName = &"bf_water"

var is_frozen: bool = false
var _surface: MeshInstance3D
var _ice: StaticBody3D
var _inside: Dictionary[BFCharacter, bool] = {}


func _enter_tree() -> void:
	add_to_group(GROUP)


## The water a point is in or just above, or null.
static func find_at(context: Node, point: Vector3) -> BFWater:
	for node: Node in context.get_tree().get_nodes_in_group(GROUP):
		var water: BFWater = node
		var local: Vector3 = water.global_transform.affine_inverse() * point
		if not water.is_frozen and absf(local.x) < water.size.x * 0.5 and absf(local.z) < water.size.z * 0.5 and local.y < 1.5 and local.y > -water.size.y - 1.0:
			return water
	return null


func _ready() -> void:
	var box: BoxMesh = BoxMesh.new()
	box.size = size
	_surface = BFShape.mesh(box, color, Vector3(0.0, -size.y * 0.5, 0.0))
	_surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_surface)
	_ice = BFShape.body(Vector3(size.x, 0.2, size.z), 0)
	_ice.position.y = -0.2
	add_child(_ice)
	var hurtbox: BFHurtbox = BFHurtbox.attach(self, Vector3(size.x, 0.3, size.z), _on_hit)
	hurtbox.position.y = -0.2
	hurtbox.filter = func(tags: Array[StringName]) -> bool: return can_freeze and not is_frozen and &"ice" in tags


func _on_hit(hit: BFHit) -> void:
	if can_freeze and not is_frozen and &"ice" in hit.tags:
		freeze()


func freeze() -> void:
	is_frozen = true
	_surface.material_override = BFShape.material(Color(0.8, 0.94, 1.0, 0.92))
	_ice.collision_layer = BF.LAYER_WORLD
	BFAudio.get_default().play_at(&"freeze", global_position)
	send(&"frozen")
	if frozen_seconds > 0.0:
		await get_tree().create_timer(frozen_seconds).timeout
		melt()


func melt() -> void:
	is_frozen = false
	_surface.material_override = BFShape.material(color)
	_ice.collision_layer = 0
	send(&"melted")


func _physics_process(_delta: float) -> void:
	var movement: BFMovementController = BF.service(&"movement")
	for node: Node in get_tree().get_nodes_in_group(BFCharacter.GROUP):
		var character: BFCharacter = node
		var local: Vector3 = global_transform.affine_inverse() * character.global_position
		var is_in: bool = not is_frozen and absf(local.x) < size.x * 0.5 and absf(local.z) < size.z * 0.5 and local.y < 0.1 and local.y > -size.y - 0.5
		if is_in == _inside.get(character, false):
			continue
		_inside[character] = is_in
		if is_in:
			movement.enter_water(character, self, global_position.y)
			BFAudio.get_default().play_at(&"splash", character.global_position)
		else:
			movement.exit_water(character, self)


func get_logic_events() -> Array[StringName]:
	return [&"frozen", &"melted"]


func get_logic_actions() -> Array[StringName]:
	var actions: Array[StringName] = super()
	actions.append_array([&"freeze", &"melt"])
	return actions


func run_action(action: StringName, argument: Variant = null) -> void:
	match action:
		&"freeze":
			freeze()
		&"melt":
			melt()
		_:
			super(action, argument)


func describe_for_solver(info: BFSolveInfo) -> void:
	info.required = null
	info.water.append([global_transform * Transform3D(Basis.IDENTITY, Vector3(0.0, -size.y, 0.0)), size])
