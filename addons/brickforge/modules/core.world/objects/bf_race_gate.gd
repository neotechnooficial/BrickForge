@tool
class_name BFRaceGate
extends BFLevelObject
## Ring of a race. The race decides which gate is next.

@export_range(1.0, 12.0, 0.5) var radius: float = 3.0
@export var color: Color = Color("ffb400")

var _ring: MeshInstance3D


func _ready() -> void:
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = radius - 0.18
	torus.outer_radius = radius
	_ring = BFShape.mesh(torus, color, Vector3.UP * radius * 0.7, true)
	_ring.rotation.x = PI * 0.5
	add_child(_ring)
	if level != null and not Engine.is_editor_hint():
		visible = false


func set_next(is_next: bool, is_after: bool = false) -> void:
	visible = is_next or is_after
	_ring.scale = Vector3.ONE if is_next else Vector3.ONE * 0.55


func contains(point: Vector3) -> bool:
	return point.distance_to(global_position + Vector3.UP * radius * 0.7) <= radius * 1.25
