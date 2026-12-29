@tool
class_name BFPartBuilder
extends RefCounted
## Converts LDraw parts into [BFPart] resources.

const SOLID_CATEGORIES: PackedStringArray = ["Brick", "Plate", "Tile", "Slope", "Wedge"]
## Parts with open spaces that players look into.
const HOLLOW_WORDS: PackedStringArray = ["Arch", "Hole", "Window", "Door", "Grille", "Clip", "Hinge", "Handle", "Open", "Hollow", "Bow", "Panel", "Wheel", "Bar", "Turntable"]

var reader: BFLDrawReader


func _init(sources: Array[BFLDrawSource]) -> void:
	reader = BFLDrawReader.new(sources)


func build(file_name: String) -> BFPart:
	var geometry: BFLDrawGeometry = reader.read_part(file_name)
	if geometry.get_triangle_count() == 0:
		return null
	var part: BFPart = BFPart.new()
	part.id = file_name.get_basename()
	part.display_name = geometry.title
	part.category = geometry.category
	part.author = geometry.author
	part.license = geometry.license
	part.studs = geometry.studs
	part.body = geometry.get_body_aabb()
	part.is_solid = is_solid(geometry)
	if part.is_solid:
		geometry.remove_inside()
	part.triangles = geometry.get_triangle_count()
	part.mesh = geometry.make_mesh(true)
	part.far_mesh = geometry.make_mesh(false)
	return part


static func is_solid(geometry: BFLDrawGeometry) -> bool:
	if geometry.category not in SOLID_CATEGORIES:
		return false
	for word: String in HOLLOW_WORDS:
		if geometry.title.contains(word):
			return false
	return true
