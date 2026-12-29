@tool
class_name BFTerrain
extends BFLevelObject
## Ground with hills. Heights are painted in the Level Editor and shown as plates.

@export var columns: int = 16
@export var rows: int = 16
@export var cell: float = 0.8
## Height in plates per cell.
@export var heights: PackedInt32Array = PackedInt32Array()
@export var color: Color = Color("4b9f4a")
## Color of the sides.
@export var side_color: Color = Color("8a5a34")


func _ready() -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = BF.LAYER_WORLD
	body.collision_mask = 0
	add_child(body)
	var mesh: ArrayMesh = make_mesh()
	var view: MeshInstance3D = MeshInstance3D.new()
	view.mesh = mesh
	add_child(view)
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = mesh.create_trimesh_shape()
	body.add_child(shape)


func get_height(column: int, row: int) -> int:
	var index: int = row * columns + column
	return heights[index] if column >= 0 and row >= 0 and column < columns and row < rows and index < heights.size() else -4


func make_mesh() -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var corner: Vector3 = Vector3(-columns * cell * 0.5, 0.0, -rows * cell * 0.5)
	for row: int in rows:
		for column: int in columns:
			var top: float = get_height(column, row) * BF.PLATE
			var a: Vector3 = corner + Vector3(column * cell, top, row * cell)
			var x: Vector3 = Vector3.RIGHT * cell
			var z: Vector3 = Vector3.BACK * cell
			var shade: Color = color.lightened(0.04 * ((column + row) % 2))
			_quad(tool, a, a + x, a + x + z, a + z, Vector3.UP, shade)
			for side: Array in [[1, 0, a + x + z, a + x, Vector3.RIGHT], [-1, 0, a, a + z, Vector3.LEFT], [0, 1, a + z, a + x + z, Vector3.BACK], [0, -1, a + x, a, Vector3.FORWARD]]:
				var drop: float = top - get_height(column + int(side[0]), row + int(side[1])) * BF.PLATE
				if drop > 0.0:
					var left: Vector3 = side[2]
					var right: Vector3 = side[3]
					_quad(tool, left, right, right + Vector3.DOWN * drop, left + Vector3.DOWN * drop, side[4] as Vector3, side_color)
	tool.set_material(BFBrickColors.get_vertex_material())
	return tool.commit()


## Corners clockwise as seen from outside.
static func _quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3, tint: Color) -> void:
	for point: Vector3 in [a, b, c, a, c, d] as Array[Vector3]:
		tool.set_normal(normal)
		tool.set_color(tint)
		tool.add_vertex(point)
