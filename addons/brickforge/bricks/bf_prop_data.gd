@tool
class_name BFPropData
extends Resource
## A brick model with moving groups and gameplay settings. Made in the Prop Creator.

@export var id: StringName
@export var display_name: String = ""
@export var author: String = ""
## Palette category.
@export var category: String = "Props"
@export var tags: PackedStringArray = PackedStringArray()
@export var bricks: BFBrickSet = BFBrickSet.new()
@export var groups: Array[BFPropGroup] = []
@export var lights: Array[BFPropLight] = []
@export var emitters: Array[BFPropEmitter] = []
## Named places, such as "seat" or "muzzle".
@export var sockets: Dictionary[StringName, Transform3D] = {}
## Level object this prop becomes, such as "core.destructible". Empty is decoration.
@export var object_type: StringName = &"core.prop"
## Values for that object.
@export var properties: Dictionary[StringName, Variant] = {}
## Number of bricks at the end of every building step, for instructions and build animations.
@export var steps: PackedInt32Array = PackedInt32Array()
@export_enum("exact", "box", "none") var collision: String = "exact"


func get_size() -> Vector3:
	return bricks.get_aabb().size


func get_group(group_name: StringName) -> int:
	for index: int in groups.size():
		if groups[index].name == group_name:
			return index
	return -1


## Most common colors, for flying bricks.
func get_main_colors(limit: int = 5) -> Array[Color]:
	var counts: Dictionary[int, int] = {}
	for code: int in bricks.colors:
		counts[code] = counts.get(code, 0) + 1
	var codes: Array[int] = counts.keys()
	codes.sort_custom(func(a: int, b: int) -> bool: return counts[a] > counts[b])
	var result: Array[Color] = []
	for code: int in codes.slice(0, limit):
		result.append(BFBrickColors.get_color(code))
	return result


func get_step_count() -> int:
	return steps.size() + (1 if steps.is_empty() or steps[-1] < bricks.size() else 0)


## Bricks that are present after a building step.
func get_step_end(step: int) -> int:
	return steps[step] if step < steps.size() else bricks.size()


## Triangles of all parts and a simple rating.
func get_statistics() -> Dictionary:
	var triangles: int = 0
	for index: int in bricks.size():
		var part: BFPart = bricks.get_part(index)
		triangles += part.triangles if part != null else 0
	var rating: String = "Excellent"
	if triangles > 60000:
		rating = "Heavy: use it rarely"
	elif triangles > 20000:
		rating = "Okay"
	elif triangles > 6000:
		rating = "Good"
	return {"bricks": bricks.size(), "triangles": triangles, "rating": rating}
