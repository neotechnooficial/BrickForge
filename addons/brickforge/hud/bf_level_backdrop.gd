@tool
class_name BFLevelBackdrop
extends Node3D
## Shows a level without playing it, for example behind the title screen. The camera flies over it slowly.

var camera: Camera3D = Camera3D.new()

var _points: PackedVector3Array = PackedVector3Array()
var _clock: float = 0.0


static func create(level_id: StringName) -> BFLevelBackdrop:
	var def: BFLevelDef = BF.api.content.get_item(&"levels", level_id) as BFLevelDef
	var data: BFLevelData = def.load_section(0) if def != null and not def.sections.is_empty() else null
	if data == null:
		return null
	var result: BFLevelBackdrop = BFLevelBackdrop.new()
	result._build(data)
	return result


func _build(data: BFLevelData) -> void:
	add_child(BFLighting.make_environment(data.environment, data.fog_density))
	add_child(BFLighting.make_sun(data.environment))
	if data.bricks.size() > 0:
		add_child(BFBrickBaker.make_node(data.bricks))
	for object: BFObjectData in data.objects:
		var node: BFLevelObject = BF.api.objects.instantiate(object)
		if node == null:
			continue
		# Only scenery. Invisible helpers and enemies stay away.
		if node is BFBlock or node is BFTerrain or node is BFPropObject or node is BFWater or node is BFDestructible:
			add_child(node)
			node.process_mode = Node.PROCESS_MODE_DISABLED
			_points.append(object.transform.origin)
		else:
			node.free()
	add_child(camera)
	_fly(0.0)


func _process(delta: float) -> void:
	_fly(delta)


func _fly(delta: float) -> void:
	_clock += delta * 0.05
	var box: AABB = AABB(_points[0] if not _points.is_empty() else Vector3.ZERO, Vector3.ZERO)
	for point: Vector3 in _points:
		box = box.expand(point)
	var middle: Vector3 = box.get_center()
	var reach: Vector3 = Vector3(minf(box.size.x * 0.35, 20.0), 0.0, minf(box.size.z * 0.35, 20.0))
	var target: Vector3 = middle + Vector3(sin(_clock * 0.7) * reach.x, 0.0, sin(_clock * 0.9) * reach.z)
	camera.position = target + Vector3(cos(_clock) * 14.0, 8.0, sin(_clock) * 14.0)
	camera.look_at_from_position(camera.position, target)
