@tool
class_name BFObjectVisuals
extends RefCounted
## Chooses between a custom prop, real bricks and one large brick.

## Boxes with more bricks than this become one large brick with drawn seams.
const MAX_FILLED: int = 160

static var _filled: Dictionary[String, BFPropData] = {}


static func load_prop(path: String) -> BFPropData:
	return load(path) as BFPropData if not path.is_empty() and ResourceLoader.exists(path) else null


static func make(prop_path: String, size: Vector3, color: Color) -> Node3D:
	var prop: BFPropData = load_prop(prop_path)
	if prop != null:
		return BFPropVisual.create(prop)
	if color.a < 1.0 or BFBrickFiller.estimate(size) > MAX_FILLED or not _fits_grid(size):
		return BFShape.brick(size, color)
	var key: String = "%s%s" % [size, color.to_html()]
	if not _filled.has(key):
		prop = BFPropData.new()
		prop.bricks = BFBrickFiller.fill(size, color)
		_filled[key] = prop
	return BFPropVisual.create(_filled[key])


static func _fits_grid(size: Vector3) -> bool:
	return is_equal_approx(size.x, snappedf(size.x, BF.STUD)) and is_equal_approx(size.z, snappedf(size.z, BF.STUD)) and is_equal_approx(size.y, snappedf(size.y, BF.PLATE)) \
		and size.x > 0.1 and size.y > 0.1 and size.z > 0.1


## Collision for the same object.
static func make_body(prop_path: String, size: Vector3, layer: int) -> StaticBody3D:
	var prop: BFPropData = load_prop(prop_path)
	if prop == null:
		return BFShape.body(size, layer)
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = layer
	body.collision_mask = 0
	if prop.collision == "none":
		return body
	var shape: CollisionShape3D = CollisionShape3D.new()
	if prop.collision == "box":
		var box: BoxShape3D = BoxShape3D.new()
		var bounds: AABB = prop.bricks.get_aabb()
		box.size = bounds.size
		shape.shape = box
		shape.position = bounds.get_center()
	else:
		shape.shape = BFBrickBaker.make_static_shape(prop.bricks, prop.bricks.get_group_indices(0))
	body.add_child(shape)
	return body


## Size of the prop, or [param size] when there is none.
static func get_size(prop_path: String, size: Vector3) -> Vector3:
	var prop: BFPropData = load_prop(prop_path)
	return prop.get_size() if prop != null else size


static func get_colors(prop_path: String, color: Color) -> Array[Color]:
	var prop: BFPropData = load_prop(prop_path)
	if prop != null:
		return prop.get_main_colors()
	return [color, color.lightened(0.15), color.darkened(0.2)]
