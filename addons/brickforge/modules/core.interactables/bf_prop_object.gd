@tool
class_name BFPropObject
extends BFLevelObject
## A prop from the Prop Creator: scenery with moving groups, or a loose physics object.

@export_file("*.tres") var prop: String = ""
## Falls and can be pushed.
@export var is_physics: bool = false
@export_range(0.1, 500.0) var mass: float = 5.0
## Damage in half hearts when a character touches it.
@export_range(0, 20) var touch_damage: int = 0
@export var damage_type: StringName = &""

var visual: BFPropVisual
var _size: Vector3 = Vector3.ONE


func _ready() -> void:
	var data: BFPropData = BFObjectVisuals.load_prop(prop)
	if data == null:
		BFLog.warn(&"objects", "'%s' has no prop." % object_name)
		return
	visual = BFPropVisual.create(data)
	_size = data.get_size()
	if not is_physics:
		add_child(visual)
		add_child(BFObjectVisuals.make_body(prop, _size, BF.LAYER_WORLD))
		return
	var body: RigidBody3D = RigidBody3D.new()
	body.mass = mass
	body.collision_layer = BF.LAYER_OBJECTS
	body.collision_mask = BF.LAYER_WORLD | BF.LAYER_OBJECTS | BF.LAYER_CHARACTERS
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	var bounds: AABB = data.bricks.get_aabb()
	box.size = bounds.size
	shape.shape = box
	shape.position = bounds.get_center()
	body.add_child(shape)
	body.add_child(visual)
	add_child(body)


func _physics_process(_delta: float) -> void:
	if touch_damage <= 0 or not is_enabled:
		return
	for node: Node in get_tree().get_nodes_in_group(BFCharacter.GROUP):
		var character: BFCharacter = node
		var offset: Vector3 = global_transform.affine_inverse() * character.global_position
		if absf(offset.x) < _size.x * 0.5 + 0.5 and absf(offset.z) < _size.z * 0.5 + 0.5 and offset.y > -1.5 and offset.y < _size.y + 0.3:
			var tags: Array[StringName] = []
			if not damage_type.is_empty():
				tags.append(damage_type)
			var hit: BFHit = BFHit.make(null, touch_damage, tags)
			hit.knockback = (character.global_position - global_position).normalized() * 5.0
			character.take_hit(hit)


func get_logic_actions() -> Array[StringName]:
	var actions: Array[StringName] = super()
	actions.append_array([&"open", &"close", &"lights_on", &"lights_off"])
	return actions


## The argument is the name of one moving group. Without it all groups move.
func run_action(action: StringName, argument: Variant = null) -> void:
	if visual != null and action in [&"lights_on", &"lights_off"]:
		visual.are_lights_on = action == &"lights_on"
	elif action not in [&"open", &"close"] or visual == null:
		super(action, argument)
	elif argument is String and not (argument as String).is_empty():
		visual.move_group(StringName(argument as String), action == &"open")
	else:
		visual.move_all(action == &"open")
