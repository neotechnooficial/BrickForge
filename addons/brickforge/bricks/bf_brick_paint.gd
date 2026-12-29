@tool
class_name BFBrickPaint
extends Resource
## Paint on one brick. Bricks that look the same share it, so it is never changed, only replaced.

## Side -> picture. Sides are "front", "back", "left", "right", "top" and "bottom" of the part itself.
@export var sides: Dictionary[StringName, BFPrintArt] = {}


## A copy with another picture on one side. Returns null when nothing is left.
static func with_art(paint: BFBrickPaint, side: StringName, art: BFPrintArt) -> BFBrickPaint:
	var result: BFBrickPaint = BFBrickPaint.new()
	if paint != null:
		result.sides = paint.sides.duplicate()
	if art == null or art.layers.is_empty():
		result.sides.erase(side)
	else:
		result.sides[side] = art
	return null if result.sides.is_empty() else result
