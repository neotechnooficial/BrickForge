@tool
class_name BFPart
extends Resource
## A brick part that is ready to use.

@export var id: String
@export var display_name: String
@export var category: String
@export var author: String
@export var license: String
## All details.
@export var mesh: ArrayMesh
## Without studs, for far away.
@export var far_mesh: ArrayMesh
## Studs on top. The Y axis is the direction of the stud.
@export var studs: Array[Transform3D] = []
## Box without studs. The lowest point is where the part sits on other parts.
@export var body: AABB
@export var triangles: int = 0
## Fills its box, so it can hide studs below it.
@export var is_solid: bool = false
