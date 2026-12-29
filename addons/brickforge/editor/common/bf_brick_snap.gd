@tool
class_name BFBrickSnap
extends RefCounted
## Works out where a new brick goes. Studs click into the bottom of parts, also on the side of a model.


## Places [param body] (turned by [param turn]) at a hit. [param step] is the grid size without a stud.
static func place(body: AABB, turn: Basis, hit: BFBrickPicker.Hit, bricks: BFBrickSet, step: float = BF.STUD, use_studs: bool = true) -> Transform3D:
	var stud: Variant = find_stud(hit, bricks) if use_studs else null
	if stud != null:
		var frame: Transform3D = _stud_frame(stud as Transform3D)
		return frame * Transform3D(turn, _origin_on_grid(Transform3D(turn, Vector3.ZERO) * body, frame.affine_inverse() * hit.point, step, BF.STUD * 0.5))
	if hit.normal.y > 0.5 or hit.brick < 0:
		var ground: Transform3D = Transform3D(Basis.IDENTITY, Vector3(0.0, hit.point.y, 0.0))
		return ground * Transform3D(turn, _origin_on_grid(Transform3D(turn, Vector3.ZERO) * body, ground.affine_inverse() * hit.point, step, 0.0))
	return _beside(body, turn, hit, step)


## The free stud closest to the hit, or null.
static func find_stud(hit: BFBrickPicker.Hit, bricks: BFBrickSet) -> Variant:
	if hit.brick < 0:
		return null
	var part: BFPart = bricks.get_part(hit.brick)
	var best: Variant = null
	var best_distance: float = BF.STUD * 1.5
	for stud: Transform3D in part.studs:
		var world: Transform3D = bricks.get_transform(hit.brick) * stud
		var distance: float = world.origin.distance_to(hit.point)
		if distance < best_distance and world.basis.y.normalized().dot(hit.normal) > 0.9:
			best = world
			best_distance = distance
	return best


## Same place, with axes that follow the world when they are parallel to it.
static func _stud_frame(stud: Transform3D) -> Transform3D:
	var up: Vector3 = stud.basis.y.normalized()
	var x: Vector3 = stud.basis.x.normalized()
	for axis: Vector3 in [Vector3.RIGHT, Vector3.FORWARD, Vector3.UP] as Array[Vector3]:
		if absf(axis.dot(up)) > 0.01:
			continue
		var match_x: float = absf(axis.dot(x))
		if match_x > 0.999 or match_x < 0.001:
			x = axis
			break
	return Transform3D(Basis(x, up, x.cross(up)), stud.origin)


## [param phase] is where a grid line lies, measured from the frame.
static func _origin_on_grid(box: AABB, point: Vector3, step: float, phase: float) -> Vector3:
	var corner: Vector3 = Vector3(
		snappedf(point.x - box.size.x * 0.5 - phase, step) + phase, 0.0,
		snappedf(point.z - box.size.z * 0.5 - phase, step) + phase)
	return corner - box.position


## Next to a brick, at the height of the mouse.
static func _beside(body: AABB, turn: Basis, hit: BFBrickPicker.Hit, step: float) -> Transform3D:
	var box: AABB = Transform3D(turn, Vector3.ZERO) * body
	var corner: Vector3 = hit.point - box.size * 0.5
	corner.y = floorf(hit.point.y / BF.PLATE + 0.01) * BF.PLATE
	corner.x = snappedf(corner.x, step)
	corner.z = snappedf(corner.z, step)
	for axis: int in [0, 2] as Array[int]:
		if absf(hit.normal[axis]) > 0.7:
			corner[axis] = hit.point[axis] if hit.normal[axis] > 0.0 else hit.point[axis] - box.size[axis]
	if hit.normal.y < -0.7:
		corner.y = hit.point.y - box.size.y
	return Transform3D(turn, corner - box.position)
