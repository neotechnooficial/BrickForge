@tool
class_name BFStudTrail
extends BFLevelObject
## Studs in a line, an arc or a circle.

@export_enum("silver", "gold", "blue", "purple") var kind: String = "silver"
@export_range(1, 100) var count: int = 6
## Line: end point relative to this object. Circle: x is the radius.
@export var extent: Vector3 = Vector3(3.0, 0.0, 0.0)
@export_enum("line", "arc", "circle") var pattern: String = "line"
@export_range(0.0, 6.0, 0.1) var arc_height: float = 1.6


func get_value() -> int:
	return {"silver": 10, "gold": 100, "blue": 1000, "purple": 10000}[kind] * count


func get_points() -> PackedVector3Array:
	var points: PackedVector3Array = PackedVector3Array()
	for index: int in count:
		var progress: float = float(index) / maxi(count - 1, 1)
		var point: Vector3 = extent * progress
		if pattern == "circle":
			point = Vector3(cos(index * TAU / count), 0.0, sin(index * TAU / count)) * maxf(absf(extent.x), 0.3)
		elif pattern == "arc":
			point.y += sin(progress * PI) * arc_height
		points.append(point + Vector3.UP * 0.35)
	return points


func _ready() -> void:
	var field: BFStudField = BFStudField.current
	if field == null:
		_show_preview()
		return
	var economy: BFEconomy = BF.service(&"economy")
	for point: Vector3 in get_points():
		field.place(global_transform * point, economy.find_kind(StringName(kind)))


## The Level Editor has no stud field.
func _show_preview() -> void:
	var tint: Color = {"silver": Color("b9c0ca"), "gold": Color("f2b705"), "blue": Color("2a7de1"), "purple": Color("9b3fd4")}[kind]
	for point: Vector3 in get_points():
		var coin: MeshInstance3D = BFShape.mesh(BFStudKind.get_mesh(), tint)
		coin.position = point
		coin.rotation.x = PI * 0.5
		add_child(coin)


func describe_for_solver(info: BFSolveInfo) -> void:
	info.required = BFTagRequirement.new()
	info.reach = maxf(1.0, extent.length())
	info.studs = get_value()
