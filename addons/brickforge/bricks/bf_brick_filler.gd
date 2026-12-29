@tool
class_name BFBrickFiller
extends RefCounted
## Fills a box with a real brick pattern, so simple blocks look built.

const BRICKS_1: Dictionary[int, String] = {8: "3008", 6: "3009", 4: "3010", 3: "3622", 2: "3004", 1: "3005"}
const BRICKS_2: Dictionary[int, String] = {8: "3007", 6: "2456", 4: "3001", 3: "3002", 2: "3003", 1: "3004"}
const PLATES_1: Dictionary[int, String] = {8: "3460", 6: "3666", 4: "3710", 3: "3623", 2: "3023b", 1: "3024"}
const PLATES_2: Dictionary[int, String] = {8: "3034", 6: "3795", 4: "3020", 3: "3021", 2: "3022", 1: "3023b"}


## The box stands on the ground, centered on the origin. Its longer side is filled with long bricks.
static func fill(size: Vector3, color: Color, variation: float = 0.05) -> BFBrickSet:
	var result: BFBrickSet = BFBrickSet.new()
	var is_turned: bool = size.z > size.x
	var length: int = maxi(roundi((size.z if is_turned else size.x) / BF.STUD), 1)
	var depth: int = maxi(roundi((size.x if is_turned else size.z) / BF.STUD), 1)
	var plates: int = maxi(roundi(size.y / BF.PLATE), 1)
	var turn: Basis = Basis(Vector3.UP, PI * 0.5) if is_turned else Basis.IDENTITY
	var tints: Array[int] = [
		BFBrickSet.direct_color(color), BFBrickSet.direct_color(color.lightened(variation)), BFBrickSet.direct_color(color.darkened(variation))]
	var bottom: int = 0
	var layer: int = 0
	while bottom < plates:
		var is_brick: bool = plates - bottom >= 3
		var height: int = 3 if is_brick else 1
		var top: float = (bottom + height) * BF.PLATE
		var row: int = 0
		while row < depth:
			var width: int = 2 if depth - row >= 2 else 1
			var column: int = 0
			while column < length:
				# Start every second layer with a short brick, like a real wall.
				@warning_ignore("integer_division")
				var wanted: int = 2 if column == 0 and (layer + row / 2) % 2 == 1 and length > 4 else 4
				var run: int = _pick_length(mini(wanted, length - column))
				var parts: Dictionary[int, String] = (BRICKS_2 if width == 2 else BRICKS_1) if is_brick else (PLATES_2 if width == 2 else PLATES_1)
				var place: Vector3 = Vector3((column + run * 0.5 - length * 0.5) * BF.STUD, top, (row + width * 0.5 - depth * 0.5) * BF.STUD)
				var basis: Basis = turn
				if width == 2 and run == 1:
					basis = turn * Basis(Vector3.UP, PI * 0.5)
				var shade: int = hash(Vector3i(column, layer, row)) % 7
				result.add(parts[run], tints[shade if shade < 3 else 0], Transform3D(basis, turn * place))
				column += run
			row += width
		bottom += height
		layer += 1
	return result


static func _pick_length(space: int) -> int:
	for option: int in [4, 3, 2, 1] as Array[int]:
		if option <= space:
			return option
	return 1


## Rough number of bricks for a box.
static func estimate(size: Vector3) -> int:
	return ceili(size.x / BF.STUD / 4.0) * ceili(size.z / BF.STUD / 2.0) * ceili(size.y / BF.BRICK)
