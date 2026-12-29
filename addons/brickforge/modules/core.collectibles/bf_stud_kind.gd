@tool
class_name BFStudKind
extends Resource
## One color of studs.

## Plate 1 x 1 round.
const PART: String = "6141"

@export var id: StringName = &"silver"
@export var value: int = 10
@export var color: Color = Color("b9c0ca")


static func make(kind: StringName, worth: int, tint: Color) -> BFStudKind:
	var result: BFStudKind = BFStudKind.new()
	result.id = kind
	result.value = worth
	result.color = tint
	return result


static var _mesh: Mesh


## The shape of every stud: a round 1 x 1 plate, 0.4 m wide, with its middle at the origin.
static func get_mesh() -> Mesh:
	if _mesh == null:
		var part: BFPart = BFParts.get_part(PART)
		if part == null:
			BFLog.warn(&"collectibles", "The part %s of the studs is missing." % PART)
			var disc: CylinderMesh = CylinderMesh.new()
			disc.top_radius = 0.2
			disc.bottom_radius = 0.2
			disc.height = 0.16
			_mesh = disc
			return _mesh
		var tool: SurfaceTool = SurfaceTool.new()
		tool.append_from(part.mesh, 0, Transform3D(Basis.IDENTITY, -part.mesh.get_aabb().get_center()))
		_mesh = tool.commit()
	return _mesh


## The shiny plastic of studs in levels and on the HUD.
static func make_material(tint: Color) -> StandardMaterial3D:
	var result: StandardMaterial3D = BFShape.material(tint, true).duplicate() as StandardMaterial3D
	result.emission_energy_multiplier = 0.35
	result.metallic = 0.5
	return result
