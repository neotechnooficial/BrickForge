@tool
class_name BFDangerMark
extends Node3D
## Red circle on the ground that fills up until something happens there.

var _seconds: float = 1.0
var _time: float = 0.0
var _fill: MeshInstance3D


static func show_at(level: BFLevelBase, point: Vector3, radius: float, seconds: float, color: Color = Color("ff3020")) -> BFDangerMark:
	var mark: BFDangerMark = BFDangerMark.new()
	mark._seconds = maxf(seconds, 0.05)
	for alpha: float in [0.25, 0.5] as Array[float]:
		var disc: CylinderMesh = CylinderMesh.new()
		disc.top_radius = radius
		disc.bottom_radius = radius
		disc.height = 0.02
		disc.rings = 0
		mark._fill = BFShape.mesh(disc, Color(color, alpha), Vector3.UP * (0.03 + alpha * 0.04), true)
		mark.add_child(mark._fill)
	level.add_effect(mark)
	mark.global_position = point
	return mark


func _process(delta: float) -> void:
	_time += BF.api.time.scaled_delta(&"enemies", delta)
	var share: float = clampf(_time / _seconds, 0.02, 1.0)
	_fill.scale = Vector3(share, 1.0, share)
	if _time > _seconds + 0.1:
		queue_free()


static func find_ground(context: Node3D, point: Vector3) -> Vector3:
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(point + Vector3.UP * 3.0, point + Vector3.DOWN * 12.0, BF.LAYER_WORLD)
	var found: Dictionary = context.get_world_3d().direct_space_state.intersect_ray(ray)
	return found.get("position", point)
