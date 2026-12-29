@tool
class_name BFShape
extends RefCounted
## Builds simple brick-look nodes for objects without a custom prop.

static var _materials: Dictionary[Color, StandardMaterial3D] = {}


static func material(color: Color, glow: bool = false) -> StandardMaterial3D:
	if not glow and _materials.has(color):
		return _materials[color]
	var result: StandardMaterial3D = StandardMaterial3D.new()
	result.albedo_color = color
	result.roughness = 0.35
	if color.a < 1.0:
		result.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if glow:
		result.emission_enabled = true
		result.emission = color
		result.emission_energy_multiplier = 1.5
	else:
		_materials[color] = result
	return result


static func mesh(mesh_resource: Mesh, color: Color, position: Vector3 = Vector3.ZERO, glow: bool = false) -> MeshInstance3D:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh_resource
	node.material_override = material(color, glow)
	node.position = position
	return node


## A box standing on the ground with studs on top.
static func brick(size: Vector3, color: Color, with_studs: bool = true, glow: bool = false) -> Node3D:
	var root: Node3D = Node3D.new()
	var box: BoxMesh = BoxMesh.new()
	box.size = size
	var block: MeshInstance3D = mesh(box, color, Vector3(0.0, size.y * 0.5, 0.0), glow)
	if not glow and color.a >= 1.0 and maxf(size.x, size.z) > 1.7:
		block.material_override = _block_material(size, color)
	root.add_child(block)
	var columns: int = int(floorf(size.x / BF.STUD + 0.01))
	var rows: int = int(floorf(size.z / BF.STUD + 0.01))
	if with_studs and columns > 0 and rows > 0 and columns * rows <= 4096:
		var studs: MultiMesh = MultiMesh.new()
		studs.transform_format = MultiMesh.TRANSFORM_3D
		studs.mesh = _stud_mesh()
		studs.instance_count = columns * rows
		for index: int in columns * rows:
			var x: float = (index % columns - (columns - 1) * 0.5) * BF.STUD
			@warning_ignore("integer_division")
			var z: float = (index / columns - (rows - 1) * 0.5) * BF.STUD
			studs.set_instance_transform(index, Transform3D(Basis.IDENTITY, Vector3(x, size.y + 0.04, z)))
		var instance: MultiMeshInstance3D = MultiMeshInstance3D.new()
		instance.multimesh = studs
		instance.material_override = material(color, glow)
		root.add_child(instance)
	return root


static func cylinder(radius: float, height: float, color: Color, glow: bool = false) -> MeshInstance3D:
	var shape: CylinderMesh = CylinderMesh.new()
	shape.top_radius = radius
	shape.bottom_radius = radius
	shape.height = height
	shape.radial_segments = 20
	return mesh(shape, color, Vector3(0.0, height * 0.5, 0.0), glow)


## Static collision box standing on the ground.
static func body(size: Vector3, layer: int = BF.LAYER_WORLD) -> StaticBody3D:
	var result: StaticBody3D = StaticBody3D.new()
	result.collision_layer = layer
	result.collision_mask = 0
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	var collision: CollisionShape3D = CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = size.y * 0.5
	result.add_child(collision)
	return result


static func label(text: String, height: float) -> Label3D:
	var result: Label3D = Label3D.new()
	result.text = text
	result.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	result.position.y = height
	result.outline_size = 12
	result.font_size = 48
	result.pixel_size = 0.006
	return result


static func _block_material(size: Vector3, color: Color) -> ShaderMaterial:
	var result: ShaderMaterial = ShaderMaterial.new()
	result.shader = preload("res://addons/brickforge/bricks/brick_block.gdshader")
	result.set_shader_parameter(&"tint", color)
	result.set_shader_parameter(&"half_size", size * 0.5)
	return result


static var _stud: CylinderMesh


static func _stud_mesh() -> CylinderMesh:
	if _stud == null:
		_stud = CylinderMesh.new()
		_stud.top_radius = 0.12
		_stud.bottom_radius = 0.12
		_stud.height = 0.08
		_stud.radial_segments = 12
		_stud.rings = 0
	return _stud
